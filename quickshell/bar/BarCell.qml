// One 28x28 bar cell (a captioned one grows along the bar): a glyph, hover fill, tooltip (BarTip), click and wheel signals.
// Idle cost: none (repaints only on hover or value change).
import QtQuick
import QtQuick.Layouts
import qs.theme

Item {
    id: cell

    property string glyph
    property bool glyphIsText: false // the glyph is letters: UI font instead of the icon font
    property color glyphColor: Theme.text
    property string label            // optional caption under the glyph (UI small)
    property bool boxed: false       // always-on surface-raised box with a 1 px border
    property string tipName          // tooltip: bold name
    property string tipText          // tooltip: detail after it
    signal clicked(int button)
    signal scrolled(int steps)       // +1 up, -1 down

    // caption under the glyph on a vertical bar, beside it on a horizontal one
    readonly property bool beside: label !== "" && !Theme.barVertical

    Layout.alignment: Qt.AlignCenter
    implicitWidth: beside ? Theme.barCell + Math.ceil(caption.implicitWidth) : Theme.barCell
    implicitHeight: label !== "" && Theme.barVertical ? Theme.barCell + Theme.fontSmall : Theme.barCell

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: cell.boxed || mouse.containsMouse ? Theme.surfaceRaised : "transparent"
        border.width: cell.boxed ? Theme.divider : 0
        border.color: mouse.containsMouse ? Theme.borderActive : Theme.border
    }

    Text {
        id: icon
        x: (Theme.barCell - width) / 2
        y: (Theme.barCell - height) / 2
        text: cell.glyph
        color: cell.glyphColor
        font.family: cell.glyphIsText ? Theme.fontUi : Theme.fontIcon
        font.pixelSize: cell.glyphIsText ? Theme.fontSize : Theme.icon
        font.weight: cell.glyphIsText ? Theme.weightBold : Theme.weightRegular
    }

    Text {
        id: caption
        visible: cell.label !== ""
        x: cell.beside ? Theme.barCell - Theme.xs : (cell.width - width) / 2
        y: cell.beside ? (cell.height - height) / 2 : cell.height - height
        text: cell.label
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
        font.weight: Theme.weightMedium
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onContainsMouseChanged: BarTip.hover(cell, mouse.containsMouse)
        onPressed: BarTip.hide()
        onClicked: e => cell.clicked(e.button)
        onWheel: e => {
            if (e.angleDelta.y !== 0)
                cell.scrolled(e.angleDelta.y > 0 ? 1 : -1);
        }
    }
}
