// Horizontal 0..1 slider: glyph button on the left, track, value on the right.
// `moved` fires while dragging, `committed` on release or wheel.
import QtQuick
import QtQuick.Layouts
import qs.theme

RowLayout {
    id: slider

    property real value: 0
    property string glyph
    property color glyphColor: Theme.text
    signal moved(real v)
    signal committed(real v)
    signal glyphClicked()

    property real dragValue: 0
    readonly property real shown: area.pressed ? dragValue : value

    Layout.fillWidth: true
    implicitHeight: Theme.row
    spacing: Theme.sm

    Text {
        text: slider.glyph
        color: slider.glyphColor
        font.family: Theme.fontIcon
        font.pixelSize: Theme.icon
        Layout.preferredWidth: Theme.icon
        MouseArea { anchors.fill: parent; onClicked: slider.glyphClicked() }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: Theme.row

        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Theme.xs
            radius: Theme.radius
            color: Theme.border
        }
        Rectangle {
            anchors { left: track.left; verticalCenter: track.verticalCenter }
            width: track.width * Math.min(1, slider.shown)   // app streams can exceed 100%
            height: Theme.xs
            radius: Theme.radius
            color: Theme.accent
        }
        Rectangle {   // handle
            anchors.verticalCenter: track.verticalCenter
            x: Math.max(0, Math.min(track.width - width, track.width * slider.shown - width / 2))
            width: Theme.sm
            height: Theme.lg
            radius: Theme.radius
            color: area.pressed || area.containsMouse ? Theme.text : Theme.accent
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true   // a drag inside a list must not scroll it
            function at(x: real): real { return Math.max(0, Math.min(1, x / width)) }
            onPressed: e => { slider.dragValue = at(e.x); slider.moved(slider.dragValue); }
            onPositionChanged: e => {
                if (pressed) { slider.dragValue = at(e.x); slider.moved(slider.dragValue); }
            }
            onReleased: e => slider.committed(at(e.x))
            onWheel: e => slider.committed(Math.max(0, Math.min(1, slider.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    Text {
        text: Math.round(slider.shown * 100).toString()
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: Theme.xl
    }
}
