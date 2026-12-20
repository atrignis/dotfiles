// Window classes that open floating and centred (hypr/user.json "float"): the
// chosen ones, the classes of the windows open now, and a field to type one.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.theme
import qs.panels

ColumnLayout {
    id: rules

    required property HyprState hypr

    Layout.fillWidth: true
    spacing: Theme.xxs

    readonly property var chosen: hypr.user.float ?? []
    readonly property var open: {
        const names = Hyprland.toplevels.values
            .map(t => t.wayland?.appId || t.lastIpcObject?.class || "")
            .filter(n => n !== "" && !chosen.includes(n));
        return Array.from(new Set(names)).sort();
    }

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    PanelHeader { title: "Floating apps" }
    Caption { text: rules.chosen.length ? "Click one to remove it. Applies to windows opened afterwards." : "None yet." }
    Repeater {
        model: rules.chosen
        delegate: PanelRow {
            required property string modelData
            Layout.fillWidth: true
            glyph: Icons.close
            label: modelData
            onClicked: rules.hypr.run(["float", "remove", modelData])
        }
    }
    Caption { visible: rules.open.length > 0; text: "Open now" }
    Repeater {
        model: rules.open
        delegate: PanelRow {
            required property string modelData
            Layout.fillWidth: true
            glyph: Icons.add
            label: modelData
            onClicked: rules.hypr.run(["float", "add", modelData])
        }
    }
    Rectangle {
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
            color: Theme.text
            selectionColor: Theme.selection
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
            onAccepted: {
                if (text.trim() === "") return;
                rules.hypr.run(["float", "add", text.trim()]);
                text = "";
            }
        }
        Caption {
            anchors { fill: input }
            visible: input.text === "" && !input.activeFocus
            verticalAlignment: Text.AlignVCenter
            text: "Window class, then Enter"
        }
    }
}
