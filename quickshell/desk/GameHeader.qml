// Title line shared by the desk games: new-game and help buttons, name, status.
// The right end stays clear for the frame's close button.
import QtQuick
import qs.theme

Item {
    id: header

    property string title
    property string status
    property color statusColor: Theme.textMuted
    property bool helpOpen: false   // the frame shows the sheet
    signal restart()

    // No width of its own: the widget is as wide as its board, so a changing
    // status can't resize it. A long status is elided instead.
    implicitWidth: 0
    width: parent ? parent.width : 0
    height: Theme.icon + 2 * Theme.xs

    Row {
    spacing: Theme.sm
    height: parent.height

    Rectangle {
        width: Theme.icon + 2 * Theme.xs
        height: width
        radius: Theme.radius
        color: area.containsMouse ? Theme.surfaceRaised : "transparent"

        Text {
            anchors.centerIn: parent
            text: Icons.restart
            color: Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: Theme.icon
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: { header.helpOpen = false; header.restart(); }
        }
    }
    Rectangle {
        width: Theme.icon + 2 * Theme.xs
        height: width
        radius: Theme.radius
        color: header.helpOpen ? Theme.selection : helpArea.containsMouse ? Theme.surfaceRaised : "transparent"

        Text {
            anchors.centerIn: parent
            text: Icons.help
            color: Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: Theme.icon
        }
        MouseArea {
            id: helpArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: header.helpOpen = !header.helpOpen
        }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: header.title
        color: Theme.text
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSize
        font.weight: Theme.weightSemibold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, header.width - x - Theme.sm - Theme.icon)
        elide: Text.ElideRight
        text: header.status
        color: header.statusColor
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    }
}
