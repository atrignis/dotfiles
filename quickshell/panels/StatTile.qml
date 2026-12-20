// A headline statistic: title, large number, one line of context and a usage bar.
import QtQuick
import QtQuick.Layouts
import qs.theme

Rectangle {
    id: tile

    property string title
    property string value
    property string detail
    property real fraction: 0      // 0..1

    Layout.fillWidth: true
    Layout.preferredWidth: 1       // equal widths side by side
    implicitHeight: column.implicitHeight + 2 * Theme.sm
    radius: Theme.radius
    color: Theme.base
    border.width: Theme.divider
    border.color: Theme.border

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.sm }
        spacing: Theme.xxs

        Text {
            text: tile.title
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        Text {
            text: tile.value
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontDisplay
            font.weight: Theme.weightSemibold
        }
        Text {
            Layout.fillWidth: true
            text: tile.detail
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: Theme.xs
            implicitHeight: Theme.sm
            radius: Theme.radius
            color: Theme.border

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, tile.fraction))
                height: parent.height
                radius: Theme.radius
                color: Theme.accent
            }
        }
    }
}
