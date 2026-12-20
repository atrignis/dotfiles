// Title line shared by the desk games: new-game and help buttons, name, status.
// The right end stays clear for the frame's close button.
import QtQuick
import qs.theme

Row {
    id: header

    property string title
    property string status
    property color statusColor: Theme.textMuted
    property bool helpOpen: false   // the frame shows the sheet
    signal restart()

    spacing: Theme.sm
    height: Theme.icon + 2 * Theme.xs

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
        text: header.status
        color: header.statusColor
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    Item {   // keeps a long status clear of the frame's close button
        width: Theme.icon
        height: 1
    }
}
