// Windows on the workspace shown on this bar's screen, one icon each (with one
// screen that is the focused workspace, user 2026-11-30).
// List: Hyprland IPC toplevels (they know their workspace), filtered on
// Hyprland.focusedWorkspace; re-filters on IPC events (workspace, window moves).
// Actions go through each window's Wayland handle (foreign-toplevel). No polling.
// Left click: focus the window. Middle click: close it.
// Icon: desktop entry for the app id (heuristic lookup), else the app id as an
// icon name, else a generic executable icon.
// Scrolls (wheel or drag) when there are more windows than fit before the clock.
// Hover: app name and window title in the shared bar tooltip (BarTip).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.theme

ListView {
    id: tasks

    required property HyprlandMonitor monitor

    Layout.alignment: Qt.AlignCenter
    orientation: Theme.barVertical ? ListView.Vertical : ListView.Horizontal
    implicitWidth: Theme.barCell
    implicitHeight: Theme.barCell
    spacing: Theme.xxs
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: Hyprland.toplevels.values.filter(t => t.workspace !== null && t.workspace === tasks.monitor?.activeWorkspace)

    delegate: Item {
        id: task
        required property HyprlandToplevel modelData
        readonly property Toplevel handle: modelData.wayland     // null until matched
        readonly property string appId: handle?.appId ?? modelData.lastIpcObject.class ?? ""
        readonly property var entry: DesktopEntries.heuristicLookup(appId)
        readonly property string appName: entry?.name || appId   // desktop entry name, e.g. "kitty"
        readonly property string tipName: appName
        readonly property string tipText: modelData.title

        width: Theme.barCell
        height: Theme.barCell

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius
            color: task.modelData.activated ? Theme.selection
                 : area.containsMouse ? Theme.surfaceRaised : "transparent"
        }

        // Focus line on the screen-edge side (state is shape + colour): the full
        // edge when square, a short inset dash inside rounded corners.
        Rectangle {
            readonly property int inset: Theme.radius > 0 ? Theme.xxs : 0
            readonly property int span: Theme.radius > 0 ? Math.round(Theme.barCell / 2) : Theme.barCell
            visible: task.modelData.activated
            x: !Theme.barVertical ? (parent.width - width) / 2
               : Theme.barPosition === "right" ? parent.width - width - inset : inset
            y: Theme.barVertical ? (parent.height - height) / 2
               : Theme.barPosition === "bottom" ? parent.height - height - inset : inset
            width: Theme.barVertical ? Theme.focusLine : span
            height: Theme.barVertical ? span : Theme.focusLine
            radius: Theme.radius > 0 ? Theme.focusLine / 2 : 0
            color: Theme.accent
        }

        IconImage {
            anchors.centerIn: parent
            implicitSize: Theme.icon
            source: Quickshell.iconPath(task.entry?.icon ?? task.appId, "application-x-executable")
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: BarTip.hover(task, area.containsMouse)
            onPressed: BarTip.hide()
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: e => {
                if (e.button === Qt.MiddleButton)
                    task.handle?.close();
                else
                    task.handle?.activate();
            }
        }
    }
}
