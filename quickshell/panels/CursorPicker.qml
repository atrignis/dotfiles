// Cursor theme and size picker, the settings window's Cursor page.
// Installed XCursor themes are listed by one bash run at creation; no polling,
// no timers. A click asks ThemeState to run theme/switch.sh.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.theme

ColumnLayout {
    id: picker

    required property var current       // parsed current.json
    required property string themeDir
    property int listRows: 4
    signal applyRequested(args: var)

    spacing: Theme.xxs

    property var themes: []
    property var defaults: ({})         // tokens.json cursor, until one is chosen
    readonly property string theme: current.cursor ?? defaults.theme ?? ""
    readonly property int size: current["cursor-size"] ?? defaults.size ?? 0

    Process {
        running: true
        command: ["bash", "-c", "shopt -s nullglob; for d in \"$HOME\"/.local/share/icons/*/cursors \"$HOME\"/.icons/*/cursors /usr/share/icons/*/cursors; do d=${d%/cursors}; printf '%s\\n' \"${d##*/}\"; done | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: picker.themes = text.split("\n").filter(n => n !== "" && n !== "default")
        }
    }
    FileView {
        path: picker.themeDir + "/tokens.json"
        onLoaded: {
            try { picker.defaults = JSON.parse(text()).cursor; }
            catch (err) { console.warn("tokens.json: " + err); }
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, Theme.rowLarge * picker.listRows)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: picker.themes
        delegate: PanelRow {
            required property string modelData
            width: ListView.view.width
            label: modelData
            selected: picker.theme === modelData
            onClicked: picker.applyRequested(["--cursor", modelData])
        }
    }

    RowLayout {   // size
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: [24, 30, 36, 48]
            delegate: PanelRow {
                required property int modelData
                Layout.fillWidth: true
                label: modelData + " px"
                selected: picker.size === modelData
                onClicked: picker.applyRequested(["--cursor-size", String(modelData)])
            }
        }
    }
}
