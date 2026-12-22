// Title line of a desk widget. The right end stays clear for the close button.
import QtQuick
import qs.theme

Item {
    id: header

    property string title
    property string detail

    // No width of its own (see GameHeader): a changing detail can't resize the widget.
    implicitWidth: 0
    width: parent ? parent.width : 0
    height: Theme.icon + 2 * Theme.xs

    Row {
    spacing: Theme.sm
    height: parent.height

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
        text: header.detail
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    }
}
