// Minesweeper: easy 9x9/10, medium 12x12/24, hard 16x16/40 (smaller squares on
// the bigger boards, all in the same square). Left click opens, right click flags (keys: hjkl or arrows
// move, Space/Enter/o opens, f flags, n restarts); a click on
// an open number whose flags are placed opens the rest around it. The first click
// is always safe. No timers: it redraws only after a click.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: game

    property var saved: null
    signal saveRequested(var state)
    property int tileSize: Theme.deskTile

    readonly property var levels: [
        { id: "easy", label: "Easy", size: 9, count: 10, scale: 0.6 },
        { id: "medium", label: "Medium", size: 12, count: 24, scale: 0.55 },
        { id: "hard", label: "Hard", size: 16, count: 40, scale: 0.5 }
    ]
    property string level: "easy"
    readonly property var rules: levels.find(l => l.id === level) ?? levels[0]
    readonly property int size: rules.size
    readonly property int count: rules.count
    readonly property int total: size * size
    // Every level fits the same square, so changing level never resizes the widget.
    readonly property int boardSide: 12 * Math.round(tileSize * 0.55) + 11 * Theme.divider
    readonly property int cell: Math.floor((boardSide - (size - 1) * Theme.divider) / size)

    property var mines: []    // `total` bools; empty until the first click
    property var open: []     // `total` bools
    property var flags: []    // `total` bools
    property int cursor: 0    // keyboard square; its outline turns accent with focus
    property bool lost: false
    property bool won: false

    readonly property string help: "Open every square that has no mine. A number counts the mines among its eight neighbours.\n\nLeft click: open. Right click: flag.\n\nClick a number whose flags are all placed to open the rest around it.\n\nKeys (click the board first): hjkl or arrows move; Space, Enter or o opens; f flags; n new game.\n\nThe first click is always safe.\n\nEasy, Medium, Hard or ↻: new game."
    property alias helpOpen: header.helpOpen

    spacing: Theme.sm
    Component.onCompleted: restore()

    function restore(): void {
        if (saved && saved.open) {
            level = saved.level ?? "easy";   // older saves are 9x9
            mines = saved.mines; open = saved.open; flags = saved.flags;
            lost = saved.lost; won = saved.won;
        } else {
            newGame("");
        }
    }
    function newGame(name: string): void {
        if (name !== "") level = name;
        const side = levels.find(l => l.id === level).size;
        cursor = Math.floor(side * side / 2 + (side % 2 ? 0 : side / 2));   // middle
        const n = levels.find(l => l.id === level).size ** 2;
        mines = [];
        open = new Array(n).fill(false);
        flags = new Array(n).fill(false);
        lost = false;
        won = false;
        persist();
    }
    function persist(): void {
        saveRequested({ level: level, mines: mines, open: open, flags: flags, lost: lost, won: won });
    }

    function around(i: int): var {
        const out = [];
        const r = Math.floor(i / size), c = i % size;
        for (let dr = -1; dr <= 1; dr++)
            for (let dc = -1; dc <= 1; dc++)
                if ((dr || dc) && r + dr >= 0 && r + dr < size && c + dc >= 0 && c + dc < size)
                    out.push((r + dr) * size + c + dc);
        return out;
    }
    function number(i: int): int { return around(i).filter(n => mines[n]).length }

    function place(first: int): void {   // no mine on or around the first click
        const safe = around(first).concat([first]);
        const free = [];
        for (let i = 0; i < total; i++)
            if (!safe.includes(i)) free.push(i);
        const m = new Array(total).fill(false);
        for (let k = 0; k < count; k++)
            m[free.splice(Math.floor(Math.random() * free.length), 1)[0]] = true;
        mines = m;
    }

    function reveal(i: int): void {
        if (lost || won || flags[i]) return;
        if (mines.length === 0) place(i);
        const o = open.slice();
        // an open number with all its flags: open the neighbours too
        const todo = !o[i] ? [i]
            : around(i).filter(n => flags[n]).length === number(i)
              ? around(i).filter(n => !o[n] && !flags[n]) : [];
        let hit = false;
        while (todo.length) {
            const at = todo.pop();
            if (o[at] || flags[at]) continue;
            o[at] = true;
            if (mines[at]) hit = true;
            else if (number(at) === 0) todo.push(...around(at));
        }
        open = o;
        lost = hit;
        won = !hit && o.filter(v => v).length === total - count;
        persist();
    }
    function flag(i: int): void {
        if (lost || won || open[i]) return;
        const f = flags.slice();
        f[i] = !f[i];
        flags = f;
        persist();
    }

    Keys.onPressed: e => {
        const k = e.key, row = Math.floor(cursor / size), col = cursor % size;
        if (k === Qt.Key_Left || k === Qt.Key_H) { if (col > 0) cursor--; }
        else if (k === Qt.Key_Right || k === Qt.Key_L) { if (col < size - 1) cursor++; }
        else if (k === Qt.Key_Up || k === Qt.Key_K) { if (row > 0) cursor -= size; }
        else if (k === Qt.Key_Down || k === Qt.Key_J) { if (row < size - 1) cursor += size; }
        else if (k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_O) reveal(cursor);
        else if (k === Qt.Key_F) flag(cursor);
        else if (k === Qt.Key_N) newGame("");
        else return;
        e.accepted = true;
    }

    GameHeader {
        id: header
        title: "Mines"
        status: game.lost ? "boom" : game.won ? "cleared!"
            : (game.count - game.flags.filter(v => v).length) + " left"
        statusColor: game.lost ? Theme.error : game.won ? Theme.success : Theme.textMuted
        onRestart: game.newGame("")
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.xxs
        Repeater {
            model: game.levels
            delegate: DeskButton {
                required property var modelData
                width: (game.boardSide - 2 * Theme.xxs) / 3
                text: modelData.label
                on: game.level === modelData.id
                onClicked: { header.helpOpen = false; game.newGame(modelData.id); game.forceActiveFocus(); }
            }
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: game.boardSide
        implicitHeight: game.boardSide

    Grid {
        id: board
        anchors.centerIn: parent
        columns: game.size
        spacing: Theme.divider

        Repeater {
            model: game.total
            delegate: Rectangle {
                id: tile
                required property int index
                readonly property bool isOpen: game.open[index] === true
                readonly property bool isMine: game.mines[index] === true
                readonly property bool showMine: isMine && (game.lost || game.won)
                readonly property int near: isOpen && !isMine ? game.number(index) : 0

                implicitWidth: game.cell
                implicitHeight: game.cell
                radius: Theme.radius
                color: showMine && isOpen ? Theme.error
                     : isOpen ? Theme.surfaceRaised : Theme.border
                border.width: game.cursor === index ? Theme.barEdge : 0
                border.color: game.activeFocus ? Theme.accent : Theme.textMuted

                Text {
                    anchors.centerIn: parent
                    text: tile.showMine ? "●" : game.flags[tile.index] ? "⚑"
                        : tile.near > 0 ? tile.near : ""
                    color: tile.showMine ? (tile.isOpen ? Theme.textOnAccent : Theme.text)
                         : game.flags[tile.index] ? Theme.error
                         : tile.near === 1 ? Theme.info : tile.near === 2 ? Theme.success
                         : tile.near === 3 ? Theme.error : Theme.accent
                    font.family: Theme.fontMono
                    font.weight: Theme.weightBold
                    font.pixelSize: game.cell < 20 ? Theme.fontSmall : Theme.fontSize
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: e => {
                        game.cursor = tile.index;
                        game.forceActiveFocus();
                        if (e.button === Qt.RightButton) game.flag(tile.index);
                        else game.reveal(tile.index);
                    }
                }
            }
        }
    }
    }
}
