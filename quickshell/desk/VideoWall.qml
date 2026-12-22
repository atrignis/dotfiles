// Video wallpaper play/pause per screen (user 2026-12-21): each screen has its own
// mpvpaper (theme/video.sh), and it moves only while THAT screen's active workspace has
// no windows AND the laptop is on AC. This sends `set_property pause` over that screen's
// mpv IPC socket ($XDG_RUNTIME_DIR/mpvpaper-<output>.sock).
// Event-driven (Hyprland IPC, UPower, current.json watcher): no timer, no process, except
// one detached video.sh run when the set of screens changes (a new screen needs its own mpvpaper).
// The connection is closed after mpv answers, so its event stream never piles up.
// IPC: `qs ipc call videowall sync` (theme/video.sh, once new mpvpaper instances listen).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

Scope {
    id: wall

    property bool hasVideo: false   // current.json .video
    signal resync()

    IpcHandler {
        target: "videowall"
        function sync(): void { wall.resync() }
    }

    // A screen was plugged or removed: let video.sh add or drop its mpvpaper (idempotent).
    Connections {
        target: Quickshell
        function onScreensChanged(): void {
            if (wall.hasVideo) Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/theme/video.sh"]);
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/theme/current.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { wall.hasVideo = !!JSON.parse(text()).video; }
            catch (err) { console.warn("current.json: " + err); }
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: one
            required property ShellScreen modelData

            property int request: 0
            readonly property bool empty: {
                const ws = Hyprland.monitorFor(one.modelData)?.activeWorkspace ?? null;
                return ws !== null && !Hyprland.toplevels.values.some(t => t.workspace === ws);
            }
            readonly property bool play: empty && !UPower.onBattery

            onPlayChanged: sync()

            // Always a fresh connection: a new mpvpaper means a new socket.
            function sync(): void {
                if (!wall.hasVideo) return;
                socket.connected = false;
                socket.connected = true;
            }

            Connections {
                target: wall
                function onResync(): void { one.sync() }
                function onHasVideoChanged(): void { one.sync() }
            }

            Socket {
                id: socket
                path: Quickshell.env("XDG_RUNTIME_DIR") + "/mpvpaper-" + one.modelData.name + ".sock"
                onConnectedChanged: {
                    if (!connected) return;
                    one.request += 1;
                    write(JSON.stringify({ command: ["set_property", "pause", !one.play], request_id: one.request }) + "\n");
                    flush();
                }
                parser: SplitParser {
                    onRead: data => {
                        if (data.includes('"request_id":' + one.request)) socket.connected = false;
                    }
                }
            }
        }
    }
}
