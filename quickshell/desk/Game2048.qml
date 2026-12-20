// 2048 on a 4x4 board. Play with arrow keys, hjkl or wasd after clicking the
// board (the window asks for on-demand keyboard focus), or drag in a direction.
// No timers, no animation: it redraws only after a move.
// Every move emits `saveRequested`; DeskStore keeps that state per workspace, so a
// game survives the widget unloading and a qs restart.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: game

    property var saved: null           // {cells, score, won, over} or null
    property int tileSize: Theme.deskTile
    signal saveRequested(var state)

    property var cells: []             // 16 values, row by row, 0 = empty
    property int score: 0
    property bool won: false           // reached 2048 (play may go on)
    property bool over: false          // no move left

    readonly property string help: "Slide the tiles; two equal numbers that meet merge. Reach 2048.\n\nClick the board, then arrows, hjkl or wasd. Or drag across it.\n\nn, r or ↻: new game."
    property alias helpOpen: header.helpOpen

    spacing: Theme.sm
    focus: true

    onSavedChanged: restore()
    Component.onCompleted: restore()

    function restore(): void {
        if (saved && saved.cells) {
            cells = saved.cells.slice();
            score = saved.score;
            won = saved.won;
            over = saved.over;
        } else {
            newGame();
        }
    }

    function newGame(): void {
        const c = new Array(16).fill(0);
        addTile(c);
        addTile(c);
        cells = c;
        score = 0;
        won = false;
        over = false;
        persist();
    }

    function persist(): void {
        saveRequested({ cells: cells.slice(), score: score, won: won, over: over });
    }

    function addTile(c: var): void {
        const free = [];
        for (let i = 0; i < 16; i++)
            if (!c[i]) free.push(i);
        if (free.length)
            c[free[Math.floor(Math.random() * free.length)]] = Math.random() < 0.9 ? 2 : 4;
    }

    // Index lines, each ordered from the edge the tiles slide toward.
    function lines(dir: string): var {
        const out = [];
        for (let k = 0; k < 4; k++) {
            let l;
            if (dir === "left" || dir === "right") l = [k * 4, k * 4 + 1, k * 4 + 2, k * 4 + 3];
            else l = [k, k + 4, k + 8, k + 12];
            if (dir === "right" || dir === "down") l.reverse();
            out.push(l);
        }
        return out;
    }

    function canMove(c: var): bool {
        for (let i = 0; i < 16; i++) {
            if (!c[i]) return true;
            if (i % 4 < 3 && c[i] === c[i + 1]) return true;
            if (i < 12 && c[i] === c[i + 4]) return true;
        }
        return false;
    }

    function move(dir: string): void {
        if (over) return;
        const c = cells.slice();
        let gained = 0;
        let moved = false;
        for (const idx of lines(dir)) {
            const vals = idx.map(i => c[i]).filter(v => v);
            const merged = [];
            for (let i = 0; i < vals.length; i++) {
                if (i + 1 < vals.length && vals[i] === vals[i + 1]) {
                    merged.push(vals[i] * 2);
                    gained += vals[i] * 2;
                    i++;
                } else {
                    merged.push(vals[i]);
                }
            }
            while (merged.length < 4) merged.push(0);
            idx.forEach((cell, k) => {
                if (c[cell] !== merged[k]) moved = true;
                c[cell] = merged[k];
            });
        }
        if (!moved) return;
        addTile(c);
        cells = c;
        score += gained;
        if (!won && c.some(v => v >= 2048)) won = true;
        over = !canMove(c);
        persist();
    }

    // Tile colours: palette roles by value band (contrast in progress.md).
    function tileColor(v: int): color {
        if (v === 0) return Theme.surfaceRaised;
        if (v <= 4) return Theme.border;
        if (v <= 16) return Theme.selection;
        if (v <= 64) return Theme.info;
        if (v <= 256) return Theme.success;
        if (v <= 1024) return Theme.warning;
        if (v === 2048) return Theme.accent;
        return Theme.error;
    }
    function tileText(v: int): color { return v <= 16 ? Theme.text : Theme.textOnAccent }

    Keys.onPressed: e => {
        const k = e.key;
        let dir = "";
        if (k === Qt.Key_Left || k === Qt.Key_H || k === Qt.Key_A) dir = "left";
        else if (k === Qt.Key_Right || k === Qt.Key_L || k === Qt.Key_D) dir = "right";
        else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_W) dir = "up";
        else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_S) dir = "down";
        else if (k === Qt.Key_N || k === Qt.Key_R) { game.newGame(); e.accepted = true; return; }
        if (dir !== "") { game.move(dir); e.accepted = true; }
    }

    GameHeader {
        id: header
        title: "2048"
        status: game.over ? "game over" : game.won ? "you made it!" : "score " + game.score
        statusColor: game.over ? Theme.error : game.won ? Theme.success : Theme.textMuted
        onRestart: game.newGame()
    }

    // The drag area sits beside the Grid, not in it (a Grid child is laid out as a cell).
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: board.implicitWidth
        implicitHeight: board.implicitHeight

        Grid {
            id: board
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
                    color: game.tileColor(value)

                    Text {
                        anchors.centerIn: parent
                        visible: tile.value > 0
                        text: tile.value
                        color: game.tileText(tile.value)
                        font.family: Theme.fontMono
                        font.weight: Theme.weightBold
                        font.pixelSize: tile.value >= 10000 ? Theme.fontSmall
                                      : tile.value >= 1024 ? Theme.fontSize : Theme.fontTitle
                    }
                }
            }
        }

        // Drag at least half a tile to move; a click just takes keyboard focus.
        MouseArea {
            property real startX: 0
            property real startY: 0
            anchors.fill: parent
            onPressed: e => { startX = e.x; startY = e.y; game.forceActiveFocus(); }
            onReleased: e => {
                const dx = e.x - startX;
                const dy = e.y - startY;
                if (Math.max(Math.abs(dx), Math.abs(dy)) < game.tileSize / 2) return;
                if (Math.abs(dx) > Math.abs(dy)) game.move(dx > 0 ? "right" : "left");
                else game.move(dy > 0 ? "down" : "up");
            }
        }
    }
}
