// A short line between bar groups, across the bar. Idle cost: none.
import QtQuick
import QtQuick.Layouts
import qs.theme

Rectangle {
    Layout.alignment: Qt.AlignCenter
    implicitWidth: Theme.barVertical ? Theme.barCell - 2 * Theme.xs : Theme.divider
    implicitHeight: Theme.barVertical ? Theme.divider : Theme.barCell - 2 * Theme.xs
    color: Theme.border
}
