// A one-line text box. Enter, or leaving the box, emits `edited` if the text changed.
// Enter alone emits `accepted`; `live` boxes are searches and emit no `edited`.
import QtQuick
import QtQuick.Layouts
import qs.theme

Rectangle {
    id: field

    property string value
    property string placeholder
    property alias text: input.text
    property bool live: false
    signal edited(text: string)
    signal accepted(text: string)
    function clear(): void { input.text = "" }

    Layout.fillWidth: true
    implicitHeight: Theme.rowLarge
    radius: Theme.radius
    color: Theme.base
    border.width: Theme.focusLine
    border.color: input.activeFocus ? Theme.accent : Theme.border

    onValueChanged: input.text = value

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        selectByMouse: true
        color: Theme.text
        selectionColor: Theme.selection
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
        Component.onCompleted: text = field.value
        onAccepted: field.accepted(text)
        onEditingFinished: if (!field.live && text !== field.value) field.edited(text)
    }
    Text {
        anchors { fill: input }
        visible: input.text === "" && !input.activeFocus
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: field.placeholder
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
}
