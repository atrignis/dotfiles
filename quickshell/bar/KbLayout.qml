// The active keyboard layout, one instance for all bars.
// Event-driven: Hyprland's `activelayout` event. `hyprctl devices -j` runs once at
// start, after a config reload, and when an unknown keyboard reports (hotplug).
// Idle cost: none (no timer, no process that stays).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: kb

    property string keyboard     // the main keyboard's name
    property string name         // full layout name, "English (US)"
    property int count: 0        // configured layouts
    property bool stale: false   // something changed while the query ran

    readonly property string code: name.startsWith("English") ? "EN"
        : name.startsWith("Arabic") ? "AR" : name.slice(0, 2).toUpperCase()

    function refresh(): void {
        if (query.running) stale = true;
        else query.running = true;
    }
    function next(): void { Quickshell.execDetached(["hyprctl", "switchxkblayout", keyboard, "next"]) }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") kb.refresh();
            else if (event.name === "activelayout") {
                // KEYBOARD,LAYOUT: a layout name may hold commas itself
                const at = event.data.indexOf(",");
                if (event.data.slice(0, at) !== kb.keyboard || query.running) kb.refresh();
                else kb.name = event.data.slice(at + 1);
            }
        }
    }

    Process {
        id: query
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const main = JSON.parse(text).keyboards.find(k => k.main);
                    if (!main) return;
                    kb.keyboard = main.name;
                    kb.name = main.active_keymap;
                    kb.count = main.layout.split(",").length;
                } catch (err) { console.warn("keyboard layout: " + err); }
            }
        }
        onExited: if (kb.stale) { kb.stale = false; Qt.callLater(kb.refresh); }
    }
}
