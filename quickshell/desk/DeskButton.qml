// Small text button used by the desk widgets.
import QtQuick
import qs.theme

Rectangle {
    id: button

    property string text
    property bool on: false
    signal clicked()

    implicitWidth: Math.max(Theme.row, label.implicitWidth + 2 * Theme.sm)
    implicitHeight: Theme.row
    radius: Theme.radius
    color: on ? Theme.selection : area.containsMouse ? Theme.surfaceRaised : "transparent"
    border.width: Theme.divider
    border.color: on ? Theme.accent : Theme.border

    Text {
        id: label
        anchors.centerIn: parent
        text: button.text
        color: Theme.text
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSize
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.clicked()
    }
}
