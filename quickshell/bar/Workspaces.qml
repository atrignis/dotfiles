// Hyprland workspaces from IPC events (no polling).
// Click: HyprlandWorkspace.activate(), which Quickshell 0.3.2 sends as
// hl.dsp.focus({ workspace = "N" }) under a Lua config (string in the binary).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.theme

GridLayout {
    required property HyprlandMonitor monitor   // each bar lists its own screen's

    id: list
    Layout.alignment: Qt.AlignCenter
    flow: Theme.barVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rows: Theme.barVertical ? -1 : 1
    columns: Theme.barVertical ? 1 : -1
    rowSpacing: Theme.xxs
    columnSpacing: Theme.xxs

    Repeater {
        model: Hyprland.workspaces

        delegate: Item {
            id: ws
            required property HyprlandWorkspace modelData
            readonly property bool focusedWs: modelData.focused
            readonly property int windows: Hyprland.toplevels.values.filter(t => t.workspace === modelData).length
            readonly property string tipName: "Workspace " + modelData.name
            readonly property string tipText: windows === 0 ? "empty"
                                            : windows === 1 ? "1 window" : windows + " windows"

            // hide special (negative id) workspaces and other screens' ones
            visible: modelData.id > 0 && modelData.monitor === list.monitor
            implicitWidth: Theme.barCell
            implicitHeight: Theme.barCell

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: ws.focusedWs ? Theme.accent
                     : area.containsMouse ? Theme.surfaceRaised : "transparent"
            }

            Text {
                anchors.centerIn: parent
                text: ws.modelData.name
                color: ws.focusedWs ? Theme.textOnAccent
                     : ws.modelData.urgent ? Theme.error
                     : ws.modelData.active ? Theme.text : Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
                font.weight: ws.focusedWs ? Theme.weightSemibold : Theme.weightRegular
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: BarTip.hover(ws, area.containsMouse)
                onPressed: BarTip.hide()
                onClicked: ws.modelData.activate()
            }
        }
    }
}
