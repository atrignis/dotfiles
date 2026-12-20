// Sticky note: click and type. One note per workspace, saved by DeskStore.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: note

    required property DeskStore store
    required property string wsName
    property int tileSize: Theme.deskTile
    readonly property int textSize: tileSize > Theme.deskTile ? Theme.fontTitle : Theme.fontSize

    spacing: Theme.sm

    DeskHeader { title: "Note"; detail: note.store.error || "workspace " + note.wsName }

    Rectangle {
        width: note.tileSize * 5
        height: note.tileSize * 4
        radius: Theme.radius
        color: Theme.surfaceRaised
        border.width: Theme.divider
        border.color: edit.activeFocus ? Theme.borderActive : Theme.border

        Flickable {
            id: view
            anchors { fill: parent; margins: Theme.sm }
            contentWidth: width
            contentHeight: edit.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            TextEdit {
                id: edit
                width: view.width
                height: Math.max(implicitHeight, view.height)
                wrapMode: TextEdit.Wrap
                color: Theme.text
                selectionColor: Theme.selection
                selectedTextColor: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: note.textSize
                Component.onCompleted: text = note.store.notes[note.wsName] ?? ""
                onTextChanged: if (activeFocus) note.store.setNote(note.wsName, text)
                onCursorRectangleChanged: {   // keep the cursor visible
                    const r = cursorRectangle;
                    if (r.y < view.contentY) view.contentY = r.y;
                    else if (r.y + r.height > view.contentY + view.height)
                        view.contentY = r.y + r.height - view.height;
                }
            }
        }

        Text {
            anchors { left: parent.left; top: parent.top; margins: Theme.sm }
            visible: edit.text === "" && !edit.activeFocus
            text: "Click to write"
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: note.textSize
        }
    }
}
