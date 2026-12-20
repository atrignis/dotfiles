// Page heading with an optional on/off switch on the right.
import QtQuick
import QtQuick.Layouts
import qs.theme

RowLayout {
    id: header

    property string title
    property bool hasSwitch: false
    property bool checked: false
    property bool hasRefresh: false
    signal toggled()
    signal refresh()

    Layout.fillWidth: true
    // a layout overrides its own implicitHeight, so fix the height here: the
    // switch must not move when the refresh button shows or hides
    Layout.preferredHeight: Theme.row
    spacing: Theme.sm

    Text {
        Layout.fillWidth: true
        text: header.title
        color: Theme.text
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontTitle
        font.weight: Theme.weightSemibold
    }

    PanelRow {   // refresh: glyph-only button, user click only
        visible: header.hasRefresh
        implicitWidth: Theme.row
        implicitHeight: Theme.row
        glyph: Icons.restart
        onClicked: header.refresh()
    }

    Rectangle {   // switch: track; knob position and fill show the state
        visible: header.hasSwitch
        implicitWidth: Theme.xl + Theme.sm
        implicitHeight: Theme.lg
        radius: Theme.radius
        color: header.checked ? Theme.accent : Theme.surfaceRaised
        border.width: Theme.divider
        border.color: header.checked ? Theme.accent : Theme.border

        Rectangle {
            width: Theme.lg - 2 * Theme.xxs
            height: width
            radius: Theme.radius
            anchors.verticalCenter: parent.verticalCenter
            x: header.checked ? parent.width - width - Theme.xxs : Theme.xxs
            color: header.checked ? Theme.textOnAccent : Theme.textMuted
        }

        MouseArea {
            anchors.fill: parent
            onClicked: header.toggled()
        }
    }
}
