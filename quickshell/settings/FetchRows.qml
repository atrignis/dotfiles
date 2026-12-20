// Which rows Fastfetch shows: drag to reorder, click to edit label, format and
// colours, add modules, text lines, blank lines or colour dots.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property FetchModel model

    Layout.fillWidth: true
    spacing: Theme.xs

    property string selected: ""
    readonly property var spec: model.spec(selected)
    readonly property var own: model.cfg.rows?.[selected] ?? ({})
    property var variables: []          // [{ name, about }] of the selected module

    onSpecChanged: {
        variables = [];
        help.running = false;
        if (spec) help.running = true;
    }

    Process {   // the format variables fastfetch offers for this module
        id: help
        command: ["fastfetch", "-h", (page.spec?.module.type ?? "") + "-format"]
        stdout: StdioCollector {
            onStreamFinished: page.variables = text.split("\n")
                .map(l => /^\s*\{([a-z0-9-]+)\}: (.*?)( \*)?$/.exec(l))
                .filter(m => m !== null)
                .map(m => ({ name: m[1], about: m[2] }))
        }
    }

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    Caption { text: "Drag a row by its handle to move it, click it to edit." }

    Column {
        id: list
        Layout.fillWidth: true
        Repeater {
            model: page.model.rows
            delegate: Item {
                id: slot
                required property string modelData
                required property int index
                width: list.width
                height: Theme.row
                z: grip.drag.active ? 1 : 0

                Rectangle {
                    id: card
                    width: slot.width
                    height: slot.height
                    radius: Theme.radius
                    color: grip.drag.active ? Theme.surfaceRaised
                         : page.selected === slot.modelData ? Theme.selection : "transparent"

                    Text {
                        id: handle
                        anchors { left: parent.left; leftMargin: Theme.sm; verticalCenter: parent.verticalCenter }
                        text: "⠿"
                        color: Theme.textMuted
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontTitle
                    }
                    Text {
                        anchors { left: handle.right; right: remove.left; leftMargin: Theme.sm; verticalCenter: parent.verticalCenter }
                        text: page.model.label(slot.modelData)
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSize
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: page.selected = page.selected === slot.modelData ? "" : slot.modelData
                    }
                    MouseArea {
                        id: grip
                        width: Theme.xl + Theme.md
                        height: parent.height
                        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        drag.target: card
                        drag.axis: Drag.YAxis
                        onReleased: {
                            const to = Math.max(0, Math.min(page.model.rows.length - 1,
                                       slot.index + Math.round(card.y / slot.height)));
                            card.y = 0;
                            if (to === slot.index) return;
                            const next = page.model.rows.slice();
                            next.splice(to, 0, next.splice(slot.index, 1)[0]);
                            page.model.setRows(next);
                        }
                        onCanceled: card.y = 0
                    }
                    PanelRow {
                        id: remove
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: Theme.row
                        glyph: Icons.close
                        onClicked: {
                            const id = slot.modelData;
                            if (page.selected === id) page.selected = "";
                            page.model.setRows(page.model.rows.filter(k => k !== id));
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {   // the selected text line
        visible: page.selected.startsWith("text-")
        Layout.fillWidth: true
        spacing: Theme.xs
        PanelHeader { title: "Text line" }
        Field {
            placeholder: "Text, then Enter. {#31} starts a colour."
            value: page.model.cfg.texts?.[page.selected] ?? ""
            onEdited: text => page.model.setIn("texts", page.selected, text)
        }
    }

    ColumnLayout {   // the selected module
        visible: page.spec !== null
        Layout.fillWidth: true
        spacing: Theme.xs

        PanelHeader { title: "Edit: " + (page.spec?.label ?? "") }
        Caption { text: "Label" }
        Field {
            placeholder: (page.spec?.module.key ?? "").trim()
            value: page.own.key ?? page.spec?.module.key ?? ""
            onEdited: text => page.model.setIn("rows", page.selected,
                Object.assign({}, page.own, { key: text }))
        }
        Caption { text: "Format" }
        Field {
            id: format
            placeholder: "Fastfetch's own format"
            value: page.own.format ?? page.spec?.module.format ?? ""
            onEdited: text => page.model.setIn("rows", page.selected,
                Object.assign({}, page.own, { format: text }))
        }
        Caption { visible: page.variables.length > 0; text: "Click to add to the format:" }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.xxs
            Repeater {
                model: page.variables
                delegate: Chip {
                    required property var modelData
                    width: name.implicitWidth + 2 * Theme.sm
                    text: "{" + modelData.name + "}"
                    onClicked: {
                        const next = format.value + "{" + modelData.name + "}";
                        page.model.setIn("rows", page.selected, Object.assign({}, page.own, { format: next }));
                    }
                    Text { id: name; visible: false; text: parent.text; font.family: Theme.fontUi; font.pixelSize: Theme.fontSize }
                }
            }
        }
        ColourPick {
            title: "Label colour"
            model: page.model
            value: page.own.keyColor
            onPicked: v => page.model.setIn("rows", page.selected, Object.assign({}, page.own, { keyColor: v }))
        }
        ColourPick {
            title: "Value colour"
            model: page.model
            value: page.own.outputColor
            onPicked: v => page.model.setIn("rows", page.selected, Object.assign({}, page.own, { outputColor: v }))
        }
        PanelRow {
            Layout.fillWidth: true
            glyph: Icons.restart
            label: "Reset this row"
            enabled: Object.keys(page.own).length > 0
            onClicked: page.model.setIn("rows", page.selected, undefined)
        }
    }

    PanelHeader { title: "Add" }
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        columnSpacing: Theme.xxs
        rowSpacing: Theme.xxs
        Repeater {
            model: page.model.catalogue.filter(m => !page.model.rows.includes(m.id))
            delegate: Chip {
                required property var modelData
                text: modelData.label
                onClicked: page.model.setRows(page.model.rows.concat([modelData.id]))
            }
        }
        Chip { text: "+ Text"; onClicked: page.model.add("text") }
        Chip { text: "+ Blank"; onClicked: page.model.add("break") }
        Chip { text: "+ Dots"; onClicked: page.model.add("dots") }
    }
}
