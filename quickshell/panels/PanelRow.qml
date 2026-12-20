// One clickable list row: glyph, label, detail. `selected` adds the 2 px accent
// focus line and the selection fill (state is shape + colour, not colour alone).
import QtQuick
import QtQuick.Layouts
import qs.theme

Item {
    id: row

    property string glyph
    property color glyphColor: Theme.text
    property string label
    property string labelFont: Theme.fontUi
    readonly property alias hovered: area.containsMouse
    property string detail
    property bool selected: false
    signal clicked()

    implicitHeight: Theme.row
    implicitWidth: Theme.barCell     // rows are stretched by their layout or ListView

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: row.selected ? Theme.selection
             : area.containsMouse && row.enabled ? Theme.surfaceRaised : "transparent"
    }

    Rectangle {   // full edge when square; a short inset dash inside rounded corners
        visible: row.selected
        x: Theme.radius > 0 ? Theme.xxs : 0
        y: (parent.height - height) / 2
        width: Theme.focusLine
        height: Theme.radius > 0 ? Math.round(parent.height / 2) : parent.height
        radius: Theme.radius > 0 ? width / 2 : 0
        color: Theme.accent
    }

    RowLayout {
        anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
        spacing: Theme.sm

        Text {   // glyph only (tabs, arrows): it fills the row and is centred
            visible: row.glyph !== ""
            text: row.glyph
            color: row.enabled ? row.glyphColor : Theme.textMuted
            font.family: Theme.fontIcon
            font.pixelSize: Theme.icon
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: row.label === ""
            Layout.preferredWidth: Theme.icon
        }
        Text {
            visible: row.label !== ""
            Layout.fillWidth: true
            text: row.label
            elide: Text.ElideRight
            color: row.enabled ? Theme.text : Theme.textMuted
            font.family: row.labelFont
            font.pixelSize: Theme.fontSize
        }
        Text {
            visible: row.detail !== ""
            text: row.detail
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSmall
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: row.clicked()
    }
}
