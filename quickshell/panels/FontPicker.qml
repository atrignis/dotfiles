// Font picker, the settings window's Fonts page. Pick a role, filter,
// hover a family to preview it, click to apply (theme/switch.sh --font). Installed families are
// listed by one bash run (fc-list) at creation; no polling, no timers.
// Icon and emoji fonts are not offered: the glyphs depend on them.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.theme

ColumnLayout {
    id: picker

    required property var current       // parsed current.json
    required property string themeDir
    property int listRows: 3
    signal applyRequested(args: var)

    spacing: Theme.xxs

    readonly property var roles: [
        { id: "ui",           label: "Interface" },
        { id: "mono",         label: "Mono" },
        { id: "clock",        label: "Clock" },
        { id: "arabic",       label: "Arabic" },
        { id: "verse-arabic", label: "Quote Arabic" },
        { id: "verse-latin",  label: "Quote Latin" }
    ]
    property string role: "ui"
    property var families: ({ all: [], mono: [], arabic: [] })
    property var defaults: ({})         // tokens.json font
    readonly property string chosen: current.fonts?.[role] ?? defaults[role] ?? ""
    property string hovered: ""          // family under the pointer
    readonly property string previewed: hovered || chosen
    readonly property var samples: ({
        "ui":           ["The quick brown fox jumps", "AaBbGg 0123456789 !?&"],
        "mono":         ["il1I 0Oo {}[]() => != ~/", "for f in *.qml; do :; done"],
        "clock":        ["12:34  56:78  90", "2026-12-19"],
        "arabic":       ["السلام عليكم ورحمة الله", "أبجد هوز حطي 12345"],
        "verse-arabic": ["السلام عليكم ورحمة الله", "أبجد هوز حطي 12345"],
        "verse-latin":  ["Shall I compare thee", "to a summer's day?"]
    })
    onShownChanged: hovered = ""         // hovered row may be gone
    readonly property var shown: {
        const kind = role === "mono" ? "mono" : role === "arabic" || role === "verse-arabic" ? "arabic" : "all";
        const q = filter.text.trim().toLowerCase();
        return families[kind].filter(f => f.toLowerCase().includes(q));
    }

    Process {
        running: true
        // lines: kind<TAB>family; spacing 90/100/110 = dual, mono, charcell
        command: ["bash", "-c", "l() { fc-list \"$2\" -f \"$1\\t%{family[0]}\\n\"; }; { l all :; l mono :spacing=90; l mono :spacing=100; l mono :spacing=110; l arabic :lang=ar; } | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = { all: [], mono: [], arabic: [] };
                for (const line of text.split("\n")) {
                    const [kind, name] = line.split("\t");
                    // same name rule as switch.sh
                    if (out[kind] && /^[A-Za-z0-9][A-Za-z0-9 _.+-]*$/.test(name)) out[kind].push(name);
                }
                picker.families = out;
            }
        }
    }
    FileView {
        path: picker.themeDir + "/tokens.json"
        onLoaded: {
            try { picker.defaults = JSON.parse(text()).font; }
            catch (err) { console.warn("tokens.json: " + err); }
        }
    }

    GridLayout {   // roles
        Layout.fillWidth: true
        columns: 3
        rowSpacing: Theme.xxs
        columnSpacing: Theme.xxs
        Repeater {
            model: picker.roles
            delegate: Chip {
                required property var modelData
                text: modelData.label
                on: picker.role === modelData.id
                dot: picker.current.fonts?.[modelData.id] !== undefined
                onClicked: picker.role = modelData.id
            }
        }
    }

    Rectangle {   // sample of the hovered family, else of the one in use
        Layout.fillWidth: true
        implicitHeight: sample.implicitHeight + 2 * Theme.xs
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.divider
        border.color: Theme.border
        clip: true

        Column {
            id: sample
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: Theme.sm; rightMargin: Theme.sm; topMargin: Theme.xs }
            Text {
                width: parent.width
                text: picker.previewed + (picker.previewed === picker.chosen ? " (in use)" : "")
                elide: Text.ElideRight
                color: Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSmall
            }
            Repeater {   // fixed line heights: the list below must not move while hovering
                model: picker.samples[picker.role]
                delegate: Text {
                    required property string modelData
                    width: sample.width
                    height: Theme.row
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: modelData
                    color: Theme.text
                    font.family: picker.previewed
                    font.pixelSize: Theme.fontTitle
                }
            }
        }
    }

    Rectangle {   // filter
        Layout.fillWidth: true
        implicitHeight: Theme.rowLarge
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.focusLine
        border.color: filter.activeFocus ? Theme.accent : Theme.border

        TextInput {
            id: filter
            anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: Theme.text
            selectionColor: Theme.selection
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        Text {
            anchors { fill: filter }
            visible: filter.text === "" && !filter.activeFocus
            verticalAlignment: Text.AlignVCenter
            text: "Filter…"
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.row * picker.listRows
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: picker.shown
        delegate: PanelRow {
            required property string modelData
            width: ListView.view.width
            label: modelData
            labelFont: modelData        // only visible rows exist
            onHoveredChanged: {
                if (hovered) picker.hovered = modelData;
                else if (picker.hovered === modelData) picker.hovered = "";
            }
            selected: picker.chosen === modelData
            onClicked: picker.applyRequested(["--font", picker.role + "=" + modelData])
        }
    }

    PanelRow {
        Layout.fillWidth: true
        label: "Default fonts"
        enabled: Object.keys(picker.current.fonts ?? {}).length > 0
        onClicked: picker.applyRequested(["--reset-fonts"])
    }
}
