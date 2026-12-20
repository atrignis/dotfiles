// One read-only statistic: name, value and, when fraction >= 0, a thin usage bar.
import QtQuick
import QtQuick.Layouts
import qs.theme

ColumnLayout {
    id: stat

    property string label
    property string value
    property real fraction: -1     // 0..1; below 0 = no bar

    Layout.fillWidth: true
    spacing: Theme.xxs

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.sm
        Layout.rightMargin: Theme.sm
        spacing: Theme.sm

        Text {
            Layout.fillWidth: true
            text: stat.label
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
        Text {
            text: stat.value
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
    }

    Rectangle {
        visible: stat.fraction >= 0
        Layout.fillWidth: true
        Layout.leftMargin: Theme.sm
        Layout.rightMargin: Theme.sm
        implicitHeight: Theme.sm
        radius: Theme.radius
        color: Theme.border

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, stat.fraction))
            height: parent.height
            radius: Theme.radius
            color: Theme.accent
        }
    }
}
