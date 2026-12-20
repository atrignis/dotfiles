// Wallpaper grid (cached thumbnails; videos are marked and played by mpvpaper).
// Thumbnails load async at a small sourceSize, only for delegates the GridView creates.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme

ColumnLayout {
    id: page

    required property ThemeState theme
    required property real viewHeight   // visible height of the window's page area

    spacing: Theme.sm

    ThemeHeading { id: heading; title: "Wallpaper"; theme: page.theme }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(cellHeight, page.viewHeight - heading.implicitHeight - page.spacing)
        cellWidth: Math.floor(width / 4)
        cellHeight: Math.round(cellWidth * 9 / 16) + Theme.xs
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.theme.wallpapers
        delegate: Item {
            id: cell
            required property var modelData
            readonly property bool chosen: page.theme.current.wallpaper === modelData.source
            width: grid.cellWidth
            height: grid.cellHeight
            Image {
                anchors { fill: parent; margins: Theme.xxs }
                source: "file://" + cell.modelData.thumb
                sourceSize: Qt.size(160, 90)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            Rectangle {   // video wallpaper marker
                anchors { left: parent.left; bottom: parent.bottom; margins: Theme.xs }
                visible: !!cell.modelData.video
                width: Theme.icon; height: Theme.icon
                radius: Theme.radius
                color: Theme.base
                Text {
                    anchors.centerIn: parent
                    text: Icons.play
                    color: Theme.text
                    font.family: Theme.fontIcon
                    font.pixelSize: Theme.icon
                }
            }
            Rectangle {   // selection ring
                anchors { fill: parent; margins: Theme.xxs }
                visible: cell.chosen
                color: "transparent"
                border.width: Theme.focusLine
                border.color: Theme.accent
            }
            MouseArea { anchors.fill: parent; onClicked: page.theme.apply(["--wallpaper", cell.modelData.name, "--reset"]) }
        }
    }
}
