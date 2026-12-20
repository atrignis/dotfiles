// Do not disturb (a mako mode; lasts until mako restarts) and a test
// notification. makoctl runs once when the page opens and once per click.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: extra

    Layout.fillWidth: true
    spacing: Theme.xs

    property bool quiet: false

    Process {
        id: mode
        running: true
        command: ["makoctl", "mode"]
        stdout: StdioCollector {
            onStreamFinished: extra.quiet = text.split("\n").includes("do-not-disturb")
        }
    }
    Process {
        id: toggle
        command: ["makoctl", "mode", "-t", "do-not-disturb"]
        onExited: mode.running = true
    }

    PanelHeader {
        title: "Do not disturb"
        hasSwitch: true
        checked: extra.quiet
        onToggled: toggle.running = true
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.bell
        label: "Send a test notification"
        onClicked: Quickshell.execDetached(["notify-send", "Test notification", "This is what a notification looks like."])
    }
}
