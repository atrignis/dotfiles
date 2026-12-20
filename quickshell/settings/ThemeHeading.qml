// Heading of a theme page: title, "applying" state and the last switch.sh error.
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: heading

    required property string title
    required property ThemeState theme

    Layout.fillWidth: true
    spacing: Theme.xs

    PanelHeader { title: heading.theme.busy ? heading.title + ": applying…" : heading.title }

    Text {
        Layout.fillWidth: true
        visible: heading.theme.error !== ""
        text: heading.theme.error
        wrapMode: Text.Wrap
        color: Theme.error
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
}
