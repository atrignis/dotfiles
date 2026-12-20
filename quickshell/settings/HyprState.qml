// Settings schema, the user's Hyprland choices and the one way to change them
// (hypr/scripts/settings.sh, run detached so a pending revert outlives the
// window). Files are watched; nothing polls. Timers: a one-shot 30 s failsafe
// after a change, and a 1 s countdown only while a risky change waits for "keep".
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: state

    readonly property string hyprDir: Quickshell.env("HOME") + "/.config/hypr"
    readonly property string script: hyprDir + "/scripts/settings.sh"
    property var schema: []       // controls of every schema page, both owners
    property var tokens: ({})     // theme/tokens.json: defaults of theme-owned controls
    property var user: ({})       // hypr/user.json
    property var status: ({})     // hypr/cache/status
    property bool busy: false
    property int secondsLeft: 0          // seconds left to keep a risky change; 0 = none
    readonly property string error: status.state === "error" || status.state === "ok" ? status.msg ?? "" : ""

    function run(args: var): void {
        if (busy) return;
        busy = true;
        failsafe.restart();
        Quickshell.execDetached(["bash", script].concat(args, ["--live"]));
    }
    function keep(): void { Quickshell.execDetached(["bash", script, "keep"]); secondsLeft = 0; }
    function revert(): void { Quickshell.execDetached(["bash", script, "undo", "--live"]); secondsLeft = 0; }

    function count(): void {
        secondsLeft = status.state === "pending" ? Math.max(0, Math.round(status.until - Date.now() / 1000)) : 0;
    }

    Timer { id: failsafe; interval: 30000; onTriggered: state.busy = false }
    Timer { interval: 1000; repeat: true; running: state.secondsLeft > 0; onTriggered: state.count() }

    Process {   // the status file must exist before it can be watched
        running: true
        command: ["bash", state.script, "init"]
        onExited: statusFile.reload()
    }
    FileView {
        id: statusFile
        path: state.hyprDir + "/cache/status"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { state.status = JSON.parse(text()); }
            catch (err) { console.warn("hypr status: " + err); return; }
            state.count();
            if (state.status.state !== "busy") state.busy = state.secondsLeft > 0;
        }
    }
    FileView {
        path: state.hyprDir + "/user.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { state.user = JSON.parse(text()); }
            catch (err) { console.warn("user.json: " + err); }
        }
    }
    FileView {
        path: state.hyprDir + "/settings-schema.json"
        onLoaded: {
            try { state.schema = JSON.parse(text()); }
            catch (err) { console.warn("settings-schema.json: " + err); }
        }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/theme/tokens.json"
        onLoaded: {
            try { state.tokens = JSON.parse(text()); }
            catch (err) { console.warn("tokens.json: " + err); }
        }
    }
}
