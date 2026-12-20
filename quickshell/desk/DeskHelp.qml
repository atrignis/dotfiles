// How-to-play sheet laid over a desk game; a click closes it. It never changes
// the widget's size, and scrolls if the text is taller than the board.
import QtQuick
import qs.theme

Rectangle {
    id: help

    property string text
    signal closed()

    color: Theme.base

    Flickable {
        anchors.fill: parent
        contentHeight: label.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Text {
            id: label
            width: parent.width
            text: help.text
            wrapMode: Text.WordWrap
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSmall
        }
        MouseArea {   // also stops clicks from reaching the board
            width: parent.width
            height: Math.max(label.height, help.height)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: help.closed()
        }
    }
}
