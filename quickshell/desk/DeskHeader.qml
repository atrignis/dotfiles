// Title line of a desk widget. The right end stays clear for the close button.
import QtQuick
import qs.theme

Row {
    id: header

    property string title
    property string detail

    spacing: Theme.sm
    height: Theme.icon + 2 * Theme.xs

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
        text: header.detail
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
}
