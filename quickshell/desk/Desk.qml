// Desk widgets: small widgets on a workspace that has no windows.
// Per screen: one window (LazyLoader) exists only while that screen's active
// workspace is empty and has a widget, so idle cost is zero whenever a window is
// open. DeskArea arranges them. Layer: Bottom (above the wallpaper, below windows).
//
// Which widgets, where and how big: DeskConfig.qml (desk.json, panel "Widgets" tab).
// Close (x on hover): hides that widget on that workspace until `reopen`, a change
// of the workspace's list or a Quickshell restart. IPC: `qs ipc call desk toggle`
// (hide/show all, this session), `qs ipc call desk reopen` (undo every close).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.theme

Scope {
    id: desk

    required property DeskConfig config

    IpcHandler {
        target: "desk"
        function toggle(): void { desk.config.hidden = !desk.config.hidden }
        function reopen(): void { desk.config.reopen() }
    }

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: slot
            required property ShellScreen modelData

            readonly property HyprlandWorkspace ws: Hyprland.monitorFor(modelData)?.activeWorkspace ?? null
            readonly property string wsName: ws?.name ?? ""
            // Same source as bar/Tasks.qml: IPC toplevels know their workspace.
            readonly property bool empty: ws !== null
                && !Hyprland.toplevels.values.some(t => t.workspace === slot.ws)
            // One string "workspace/kind,workspace/kind": it changes only when what
            // is shown changes, so widgets are not rebuilt on other events.
            readonly property string shown: !empty ? ""
                : desk.config.visibleFor(wsName).map(kind => wsName + "/" + kind).join(",")

            LazyLoader {
                active: slot.shown !== ""

                PanelWindow {
                    screen: slot.modelData
                    // the whole free screen; only the widgets take the pointer
                    anchors { top: true; bottom: true; left: true; right: true }
                    margins { top: Theme.gapsOut; bottom: Theme.gapsOut; left: Theme.gapsOut; right: Theme.gapsOut }
                    exclusiveZone: 0
                    color: "transparent"
                    mask: Region { regions: parts.instances }

                    Variants {
                        id: parts
                        model: widgets.rects
                        delegate: Region {
                            required property var modelData
                            x: modelData.x
                            y: modelData.y
                            width: modelData.width
                            height: modelData.height
                        }
                    }

                    WlrLayershell.namespace: "qs-desk"
                    WlrLayershell.layer: WlrLayer.Bottom
                    // widgets with typing take the keyboard after a click
                    WlrLayershell.keyboardFocus: widgets.items.some(i => desk.config.takesKeys(i.slice(i.lastIndexOf("/") + 1)))
                        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

                    DeskArea {
                        id: widgets
                        anchors.fill: parent
                        config: desk.config
                        items: slot.shown === "" ? [] : slot.shown.split(",")
                    }
                }
            }
        }
    }
}
