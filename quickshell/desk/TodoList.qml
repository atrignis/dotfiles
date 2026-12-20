// To-do list, the same on every workspace. Type and press Enter to add; click a
// line to tick it; x removes it.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: todo

    required property DeskStore store
    property int tileSize: Theme.deskTile
    readonly property int textSize: tileSize > Theme.deskTile ? Theme.fontTitle : Theme.fontSize

    spacing: Theme.sm

    DeskHeader {
        title: "To-do"
        detail: todo.store.error || todo.store.todos.filter(t => !t.done).length + " left"
    }

    ListView {
        id: list
        width: todo.tileSize * 5
        height: Theme.row * Math.round(todo.tileSize / Theme.sm - 1)   // fixed, so neighbours stay put
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: todo.store.todos
        delegate: Item {
            id: item
            required property var modelData
            required property int index
            width: list.width
            height: Theme.row

            Rectangle {
                anchors.fill: parent
                color: toggle.containsMouse ? Theme.surfaceRaised : "transparent"
            }
            Text {
                id: mark
                anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: Theme.xs }
                width: Theme.icon
                text: item.modelData.done ? Icons.check : "·"
                color: item.modelData.done ? Theme.success : Theme.textMuted
                font.family: Theme.fontIcon
                font.pixelSize: Theme.icon
                horizontalAlignment: Text.AlignHCenter
            }
            Text {
                anchors {
                    left: mark.right; right: remove.left; verticalCenter: parent.verticalCenter
                    leftMargin: Theme.xs
                }
                text: item.modelData.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: item.modelData.done ? Theme.textMuted : Theme.text
                font.family: Theme.fontUi
                font.pixelSize: todo.textSize
                font.strikeout: item.modelData.done
            }
            MouseArea {
                id: toggle
                anchors { fill: parent; rightMargin: Theme.row }
                hoverEnabled: true
                onClicked: todo.store.toggleTodo(item.index)
            }
            Text {
                id: remove
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: Theme.row
                text: Icons.close
                color: removeArea.containsMouse ? Theme.error : Theme.textMuted
                font.family: Theme.fontIcon
                font.pixelSize: Theme.icon
                horizontalAlignment: Text.AlignHCenter
                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: todo.store.removeTodo(item.index)
                }
            }
        }
    }

    Rectangle {
        width: todo.tileSize * 5
        height: Theme.row
        radius: Theme.radius
        color: Theme.surfaceRaised
        border.width: Theme.divider
        border.color: input.activeFocus ? Theme.borderActive : Theme.border

        TextInput {
            id: input
            anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.text
            selectionColor: Theme.selection
            selectedTextColor: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: todo.textSize
            onAccepted: {
                const value = text;
                text = "";
                todo.store.addTodo(value);
            }
        }
        Text {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: Theme.sm }
            visible: input.text === "" && !input.activeFocus
            text: "Add a task, press Enter"
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: todo.textSize
        }
    }
}
