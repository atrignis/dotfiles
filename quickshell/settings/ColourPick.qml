// A colour for Fastfetch: a theme role (follows theme switches), a fixed
// #RRGGBB, or the default.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: pick

    required property string title
    required property var value          // role, "#rrggbb" or undefined
    required property FetchModel model
    signal picked(value: var)

    Layout.fillWidth: true
    spacing: Theme.xxs

    readonly property var roles: ["text", "text-muted", "accent", "border", "success", "warning", "error", "info"]

    Text {
        text: pick.title + ": " + (pick.value ?? "default")
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: pick.roles
            delegate: Rectangle {
                id: swatch
                required property string modelData
                implicitWidth: Theme.row
                implicitHeight: Theme.row
                radius: Theme.radius
                color: pick.model.colour(modelData, Theme.text)
                border.width: pick.value === modelData ? Theme.focusLine : Theme.divider
                border.color: pick.value === modelData ? Theme.text : Theme.border
                MouseArea { anchors.fill: parent; onClicked: pick.picked(swatch.modelData) }
            }
        }
        Field {
            placeholder: "#RRGGBB"
            value: String(pick.value ?? "").startsWith("#") ? pick.value : ""
            onEdited: text => {
                const m = /^#?([0-9a-fA-F]{6})$/.exec(text.trim());
                if (m) pick.picked("#" + m[1].toUpperCase());
            }
        }
        PanelRow {
            enabled: pick.value !== undefined
            implicitWidth: Theme.row
            glyph: Icons.restart
            onClicked: pick.picked(undefined)
        }
    }
}
