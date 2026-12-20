// One control from settings-schema.json: a switch (bool), a stepper (int,
// float) or a row of choices (enum, optionally with free text). Shows a reset
// button when the value was changed. Stepper clicks are collected for 700 ms
// (one-shot) before one change is made.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: row

    required property var control      // schema entry
    required property var value
    required property bool changed     // differs from the default by the user's choice
    property bool locked: false        // a change is being applied
    signal picked(value: var)
    signal cleared()

    Layout.fillWidth: true
    spacing: Theme.xxs

    readonly property bool numeric: control.type === "int" || control.type === "float"
    property var draft: undefined      // stepper value not yet applied
    readonly property var shown: draft ?? value
    onValueChanged: draft = undefined

    function step(by: int): void {
        const next = Math.max(control.min, Math.min(control.max, Number(shown) + by * control.step));
        draft = Math.round(next * 100) / 100;
        debounce.restart();
    }
    function format(v: var): string {
        if (v === undefined) return "";
        return control.type === "float" ? Number(v).toFixed(2) : String(v);
    }

    Timer {
        id: debounce
        interval: 700
        onTriggered: {
            if (row.locked) restart();
            else if (row.draft !== undefined && row.draft !== row.value) row.picked(row.draft);
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs

        Text {
            Layout.fillWidth: true
            text: row.control.label
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        PanelRow {   // back to the default
            visible: row.changed
            enabled: !row.locked
            implicitWidth: Theme.row
            glyph: Icons.restart
            onClicked: row.cleared()
        }
        Chip {
            visible: row.control.type === "bool"
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.xl * 3
            text: row.value === true ? "On" : "Off"
            on: row.value === true
            onClicked: if (!row.locked) row.picked(row.value !== true)
        }
        Chip {
            visible: row.numeric
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.row
            text: "−"
            onClicked: row.step(-1)
        }
        Text {
            visible: row.numeric
            Layout.preferredWidth: Theme.xl * 2
            horizontalAlignment: Text.AlignHCenter
            text: row.format(row.shown)
            color: row.draft === undefined ? Theme.text : Theme.accent
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        Chip {
            visible: row.numeric
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.row
            text: "+"
            onClicked: row.step(1)
        }
    }

    Flow {   // choices
        visible: row.control.type === "enum"
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: row.control.options ?? []
            delegate: Chip {
                required property var modelData
                width: Math.max(Theme.xl * 3, label.implicitWidth + 2 * Theme.md)
                text: modelData.label
                on: row.value === modelData.value
                onClicked: if (!row.locked && row.value !== modelData.value) row.picked(modelData.value)
                Text { id: label; visible: false; text: parent.text; font.family: Theme.fontUi; font.pixelSize: Theme.fontSize }
            }
        }
    }

    Rectangle {   // free text, Enter applies
        visible: row.control.free === true
        Layout.fillWidth: true
        implicitHeight: Theme.rowLarge
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.focusLine
        border.color: input.activeFocus ? Theme.accent : Theme.border

        TextInput {
            id: input
            anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            readOnly: row.locked
            text: row.control.free === true ? String(row.value ?? "") : ""
            color: Theme.text
            selectionColor: Theme.selection
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
            onAccepted: if (!row.locked) row.picked(text.trim())
        }
    }
}
