// A centred button for WidgetsPage; `on` = accent border and selection fill.
import QtQuick
import QtQuick.Layouts
import qs.theme

Rectangle {
    id: chip
    property string text
    property string glyph
    property bool on: false
    property bool dot: false
    signal clicked()
    Layout.fillWidth: true
    Layout.preferredWidth: 1       // equal widths within a row
    implicitHeight: Theme.row
    radius: Theme.radius
    color: on ? Theme.selection : chipArea.containsMouse ? Theme.surfaceRaised : "transparent"
    border.width: Theme.divider
    border.color: on ? Theme.accent : Theme.border

    Row {
        anchors.centerIn: parent
        spacing: Theme.xs
        Text {
            visible: chip.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: chip.glyph
            color: Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: Theme.icon
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.text
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
    }
    Rectangle {   // marks a workspace that has widgets
        visible: chip.dot
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.xxs }
        width: Theme.xs
        height: Theme.xxs
        color: Theme.accent
    }
    MouseArea {
        id: chipArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: chip.clicked()
    }
}
