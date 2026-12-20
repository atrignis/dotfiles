// System tray (StatusNotifierItem). Event-driven; no polling.
// Left: activate (or menu if the item is menu-only). Middle: secondary. Right: menu.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.theme

GridLayout {
    id: tray
    Layout.alignment: Qt.AlignCenter
    flow: Theme.barVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rows: Theme.barVertical ? -1 : 1
    columns: Theme.barVertical ? 1 : -1
    rowSpacing: Theme.xxs
    columnSpacing: Theme.xxs

    QsMenuAnchor {
        id: menuAnchor
        anchor.edges: BarTip.away
        anchor.gravity: BarTip.away
    }

    // Hidden items: Blueman (the bar has its own Bluetooth icon and panel; user
    // 2026-11-30). Matched on id or title because the exact SNI id is unverified.
    function hidden(item: SystemTrayItem): bool {
        return /blueman/i.test(item.id) || /blueman/i.test(item.title);
    }

    Repeater {
        model: SystemTray.items.values.filter(i => !tray.hidden(i))

        delegate: Item {
            id: entry
            required property SystemTrayItem modelData
            // apps may send markup or line breaks: flatten to one plain line
            readonly property string tipName: modelData.tooltipTitle || modelData.title || modelData.id
            readonly property string tipText: modelData.tooltipDescription
                .replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim()

            implicitWidth: Theme.barCell
            implicitHeight: Theme.barCell

            function openMenu(): void {
                if (!modelData.hasMenu) return;
                menuAnchor.menu = modelData.menu;
                menuAnchor.anchor.item = entry;
                menuAnchor.open();
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: area.containsMouse ? Theme.surfaceRaised : "transparent"
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: Theme.icon
                source: entry.modelData.icon
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onContainsMouseChanged: BarTip.hover(entry, area.containsMouse)
                onPressed: BarTip.hide()
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: e => {
                    if (e.button === Qt.RightButton || (e.button === Qt.LeftButton && entry.modelData.onlyMenu))
                        entry.openMenu();
                    else if (e.button === Qt.LeftButton)
                        entry.modelData.activate();
                    else
                        entry.modelData.secondaryActivate();
                }
                onWheel: e => entry.modelData.scroll(e.angleDelta.y, false)
            }
        }
    }
}
