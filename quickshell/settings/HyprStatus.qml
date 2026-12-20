// The last message of hypr/scripts/settings.sh, shown only when there is one.
import QtQuick
import QtQuick.Layouts
import qs.theme

Text {
    required property HyprState hypr

    Layout.fillWidth: true
    visible: hypr.error !== ""
    text: hypr.error
    wrapMode: Text.Wrap
    color: hypr.status.state === "error" ? Theme.error : Theme.warning
    font.family: Theme.fontUi
    font.pixelSize: Theme.fontSmall
}
