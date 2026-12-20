// Screenshots: one-off captures and the interval series. Both run the scripts in
// hypr/scripts/, detached and only on a click. No timers, no polling: the series
// script keeps its PID in a lock file and empties it on exit, and that file is
// watched while this page exists.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme

ColumnLayout {
    id: page

    signal closeRequested()

    spacing: Theme.xxs

    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts"
    readonly property string folder: Quickshell.env("HOME") + "/Pictures/Screenshots"
    property bool running: false
    property int every: 5     // seconds between shots
    property int count: 30    // shots per series; 0 = until stopped

    readonly property var shots: [
        { mode: "area",   label: "Area or window",  glyph: Icons.crop },
        { mode: "screen", label: "Whole screen",    glyph: Icons.monitor },
        { mode: "active", label: "Focused window",  glyph: Icons.windowFrame },
        { mode: "edit",   label: "Area, annotate",  glyph: Icons.pencil }
    ]

    // The panel closes first; the short sleep keeps it out of the picture.
    function later(command: var): void {
        Quickshell.execDetached(["bash", "-c", "sleep 0.3; exec \"$0\" \"$@\""].concat(command));
        page.closeRequested();
    }

    function toggleSeries(): void {
        const script = page.scripts + "/screenshot-series.sh";
        if (page.running) Quickshell.execDetached([script, "stop"]);
        else page.later([script, String(page.every), String(page.count)]);
    }

    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/screenshot-series.lock"
        printErrors: false      // missing until the first series of the session
        watchChanges: true
        onFileChanged: reload()
        onLoaded: page.running = text().trim() !== ""
        onLoadFailed: page.running = false
    }

    PanelHeader { title: "Screenshots" }

    Repeater {
        model: page.shots
        delegate: PanelRow {
            required property var modelData
            Layout.fillWidth: true
            glyph: modelData.glyph
            label: modelData.label
            onClicked: page.later([page.scripts + "/screenshot.sh", modelData.mode])
        }
    }

    Text {
        Layout.topMargin: Theme.sm
        text: "Every"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: [2, 5, 10, 30, 60]
            delegate: Chip {
                required property int modelData
                text: modelData + " s"
                on: page.every === modelData
                onClicked: page.every = modelData
            }
        }
    }

    Text {
        text: "Shots"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: [10, 30, 100, 0]
            delegate: Chip {
                required property int modelData
                text: modelData === 0 ? "No limit" : String(modelData)
                on: page.count === modelData
                onClicked: page.count = modelData
            }
        }
    }

    PanelRow {
        Layout.fillWidth: true
        Layout.topMargin: Theme.xs
        implicitHeight: Theme.rowLarge
        glyph: page.running ? Icons.stop : Icons.play
        glyphColor: page.running ? Theme.error : Theme.text
        label: page.running ? "Stop series" : "Start series"
        detail: page.running ? "running" : ""
        selected: page.running
        onClicked: page.toggleSeries()
    }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.folder
        label: "Open folder"
        onClicked: {
            Quickshell.execDetached(["bash", "-c", "mkdir -p \"$0\" && exec kitty -T yazi yazi \"$0\"", page.folder]);
            page.closeRequested();
        }
    }
}
