// 15-puzzle: click a tile in line with the gap to slide it (or use the arrow
// keys or hjkl) until the numbers run 1-15. Shuffled by legal moves, so always solvable.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: game

    property var saved: null
    signal saveRequested(var state)
    property int tileSize: Theme.deskTile

    property var cells: []    // 16 numbers, 0 = the gap
    property int moves: 0
    readonly property bool solved: cells.length === 16 && cells.every((v, i) => v === (i + 1) % 16)

    readonly property string help: "Order the tiles 1–15, gap last. An accent border marks a placed tile.\n\nClick a tile in line with the gap to slide it, then arrows or hjkl work too.\n\n↻: new shuffle."
    property alias helpOpen: header.helpOpen

    spacing: Theme.sm
    Component.onCompleted: restore()

    function restore(): void {
        if (saved && saved.cells) { cells = saved.cells; moves = saved.moves; }
        else newGame();
    }
    function persist(): void { saveRequested({ cells: cells, moves: moves }) }

    // Slide the tiles between `at` and the gap; same row or column only.
    function slid(grid: var, at: int): var {
        const gap = grid.indexOf(0);
        let step = 0;
        if (at !== gap && Math.floor(at / 4) === Math.floor(gap / 4)) step = at > gap ? 1 : -1;
        else if (at !== gap && at % 4 === gap % 4) step = at > gap ? 4 : -4;
        if (!step) return null;
        const c = grid.slice();
        for (let i = gap; i !== at; i += step) c[i] = c[i + step];
        c[at] = 0;
        return c;
    }
    function press(at: int): void {
        if (solved) return;
        const c = slid(cells, at);
        if (!c) return;
        cells = c;
        moves++;
        persist();
    }
    function newGame(): void {
        let c = Array.from({ length: 16 }, (v, i) => (i + 1) % 16);
        let last = -1;
        for (let k = 0; k < 200; k++) {
            const gap = c.indexOf(0);
            const next = [gap - 4, gap + 4, gap % 4 ? gap - 1 : -1, gap % 4 < 3 ? gap + 1 : -1]
                .filter(i => i >= 0 && i < 16 && i !== last);
            last = gap;
            c = slid(c, next[Math.floor(Math.random() * next.length)]);
        }
        cells = c;
        moves = 0;
        persist();
    }

    Keys.onPressed: e => {   // the arrow is the way a tile slides into the gap
        const gap = cells.indexOf(0);
        let at = -1;
        if ((e.key === Qt.Key_Left || e.key === Qt.Key_H) && gap % 4 < 3) at = gap + 1;
        else if ((e.key === Qt.Key_Right || e.key === Qt.Key_L) && gap % 4 > 0) at = gap - 1;
        else if ((e.key === Qt.Key_Up || e.key === Qt.Key_K) && gap < 12) at = gap + 4;
        else if ((e.key === Qt.Key_Down || e.key === Qt.Key_J) && gap > 3) at = gap - 4;
        else return;
        press(at);
        e.accepted = true;
    }

    GameHeader {
        id: header
        title: "15-puzzle"
        status: game.solved ? "solved in " + game.moves : game.moves + " moves"
        statusColor: game.solved ? Theme.success : Theme.textMuted
        onRestart: game.newGame()
    }

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        columns: 4
        spacing: Theme.xs
        Repeater {
            model: 16
            delegate: Rectangle {
                id: tile
                required property int index
                readonly property int value: game.cells[index] ?? 0
                implicitWidth: game.tileSize
                implicitHeight: game.tileSize
                radius: Theme.radius
                color: value ? Theme.surfaceRaised : "transparent"
                border.width: value ? Theme.divider : 0
                border.color: value === (index + 1) % 16 ? Theme.accent : Theme.border

                Text {
                    anchors.centerIn: parent
                    text: tile.value || ""
                    color: Theme.text
                    font.family: Theme.fontMono
                    font.weight: Theme.weightBold
                    font.pixelSize: Theme.fontTitle
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: { game.press(tile.index); game.forceActiveFocus(); }
                }
            }
        }
    }
}
