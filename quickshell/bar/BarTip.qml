// The one tooltip for every bar item: a bold name plus an optional detail, on
// the screen side of the item, after 500 ms of hovering. An item has `tipName` and
// `tipText` properties and calls hover() when the pointer enters or leaves;
// the text stays bound, so it follows wheel changes while shown. A long detail
// wraps at the panel width, up to 3 lines, then is elided.
// Idle cost: none. The popup exists only while shown (LazyLoader); the one-shot
// timer runs only while hovering.
pragma Singleton
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme

Singleton {
    id: tip

    property Item item: null     // the hovered item
    property bool shown: false

    // the side of a bar item that faces the screen (tooltips, tray menus)
    readonly property int away: Theme.barPosition === "left" ? Edges.Right
        : Theme.barPosition === "right" ? Edges.Left
        : Theme.barPosition === "top" ? Edges.Bottom : Edges.Top

    function hover(target: Item, inside: bool): void {
        if (inside) {
            item = target;
            shown = false;
            delay.restart();
        } else if (item === target) {
            hide();
        }
    }

    function hide(): void {
        delay.stop();
        shown = false;
        item = null;
    }

    Timer { id: delay; interval: 500; onTriggered: tip.shown = true }

    LazyLoader {
        active: tip.shown && tip.item !== null

        PopupWindow {
            id: popup

            // The item's box grown by `clear` on every side (past the bar's
            // border), so the same rectangle serves all four bar positions.
            readonly property int clear: Theme.sm + Theme.barEdge
            readonly property point at: tip.item?.mapToItem(null, 0, 0) ?? Qt.point(0, 0)

            anchor.window: tip.item?.QsWindow.window ?? null
            anchor.rect.x: at.x - clear
            anchor.rect.y: at.y - clear
            anchor.rect.width: (tip.item?.width ?? 0) + 2 * clear
            anchor.rect.height: (tip.item?.height ?? 0) + 2 * clear
            anchor.edges: tip.away
            anchor.gravity: tip.away
            // ceil: a fractional text width rounded down would wrap the detail
            implicitWidth: Math.min(Theme.panelWidth, Math.ceil(row.implicitWidth) + 2 * Theme.sm)
            implicitHeight: Math.ceil(row.implicitHeight) + 2 * Theme.xs
            color: "transparent"
            visible: true

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: Theme.surfaceRaised
                border.width: Theme.divider
                border.color: Theme.border

                // PlainText: titles with < or & show as typed.
                RowLayout {
                    id: row
                    // Not fill: the row keeps its own height, so both texts share a top line.
                    anchors {
                        left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                        leftMargin: Theme.sm; rightMargin: Theme.sm
                    }
                    spacing: Theme.sm

                    readonly property string name: tip.item?.tipName ?? ""
                    readonly property string detail: tip.item?.tipText ?? ""

                    Text {
                        visible: row.name !== ""
                        Layout.alignment: Qt.AlignTop
                        text: row.name
                        textFormat: Text.PlainText
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSize
                        font.weight: Theme.weightBold
                    }
                    Text {
                        visible: row.detail !== "" && row.detail !== row.name
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        text: row.detail
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSize
                    }
                }
            }
        }
    }
}
