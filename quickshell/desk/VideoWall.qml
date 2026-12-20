// Video wallpaper play/pause (user 2026-12-19): mpvpaper moves only while a screen's
// active workspace has no windows AND the laptop is on AC. theme/video.sh starts it
// paused with an mpv IPC socket; this sends `set_property pause` over that socket.
// Event-driven (Hyprland IPC, UPower, current.json watcher): no timer, no process.
// The connection is closed after mpv answers, so its event stream never piles up.
// IPC: `qs ipc call videowall sync` (theme/video.sh, once a new mpvpaper listens).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

Scope {
    id: wall

    property bool hasVideo: false   // current.json .video
    property int request: 0

    readonly property bool desktopVisible: Quickshell.screens.some(screen => {
        const ws = Hyprland.monitorFor(screen)?.activeWorkspace ?? null;
        return ws !== null && !Hyprland.toplevels.values.some(t => t.workspace === ws);
    })
    readonly property bool play: desktopVisible && !UPower.onBattery

    onPlayChanged: sync()
    onHasVideoChanged: sync()

    // Always a fresh connection: a new mpvpaper means a new socket.
    function sync(): void {
        if (!hasVideo) return;
        socket.connected = false;
        socket.connected = true;
    }

    IpcHandler {
        target: "videowall"
        function sync(): void { wall.sync() }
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

    Socket {
        id: socket
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/mpvpaper.sock"
        onConnectedChanged: {
            if (!connected) return;
            wall.request += 1;
            write(JSON.stringify({ command: ["set_property", "pause", !wall.play], request_id: wall.request }) + "\n");
            flush();
        }
        parser: SplitParser {
            onRead: data => {
                if (data.includes('"request_id":' + wall.request)) socket.connected = false;
            }
        }
    }
}
