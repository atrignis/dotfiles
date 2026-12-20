// Sudoku. Click a cell, then type 1-9 or use the number row; 0, Delete or
// Backspace clears; arrows or hjkl move. A new puzzle is generated on request and has
// exactly one solution. Clashing digits turn `error` red. No timers.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: game

    property var saved: null
    signal saveRequested(var state)
    property int tileSize: Theme.deskTile
    readonly property int cell: Math.round(tileSize * 0.6)

    readonly property var levels: [
        { id: "easy", label: "Easy", blanks: 36 },
        { id: "medium", label: "Medium", blanks: 46 },
        { id: "hard", label: "Hard", blanks: 52 }
    ]
    property string level: "easy"
    property var given: []     // 81 digits, 0 = blank
    property var cells: []     // 81 digits as filled so far
    property int selected: -1
    readonly property var clashes: conflicts(cells)
    readonly property bool solved: cells.length === 81 && !cells.includes(0) && !clashes.includes(true)

    readonly property string help: "Fill every row, column and 3×3 box with 1–9. Clashing digits turn red.\n\nClick a square, then type 1–9 or use the number row.\n\n0, Delete, Backspace or ×: clear. Arrows or hjkl: move.\n\nEasy, Medium, Hard or ↻: new puzzle."
    property alias helpOpen: header.helpOpen

    spacing: Theme.sm
    Component.onCompleted: restore()

    function restore(): void {
        if (saved && saved.cells) {
            level = saved.level; given = saved.given; cells = saved.cells;
        } else {
            newGame(level);
        }
    }
    function persist(): void { saveRequested({ level: level, given: given, cells: cells }) }

    function newGame(name: string): void {
        level = name;
        selected = -1;
        given = generate(levels.find(l => l.id === name).blanks);
        cells = given.slice();
        persist();
    }

    function shuffled(list: var): var {
        const a = list.slice();
        for (let i = a.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1));
            const t = a[i]; a[i] = a[j]; a[j] = t;
        }
        return a;
    }

    // A solved grid: a fixed pattern with bands, rows, stacks, columns and digits shuffled.
    function solution(): var {
        const order = () => {   // no flatMap in Qt's JS engine
            const out = [];
            for (const b of shuffled([0, 1, 2]))
                for (const i of shuffled([0, 1, 2]))
                    out.push(b * 3 + i);
            return out;
        };
        const rows = order(), cols = order(), digits = shuffled([1, 2, 3, 4, 5, 6, 7, 8, 9]);
        const out = [];
        for (const r of rows)
            for (const c of cols)
                out.push(digits[(3 * (r % 3) + Math.floor(r / 3) + c) % 9]);
        return out;
    }

    // Number of solutions, stopping at 2. Fills the most constrained blank first.
    function solutions(grid: var): int {
        const rows = new Array(9).fill(0), cols = new Array(9).fill(0), boxes = new Array(9).fill(0);
        const blanks = [];
        for (let i = 0; i < 81; i++) {
            const r = Math.floor(i / 9), c = i % 9, b = Math.floor(r / 3) * 3 + Math.floor(c / 3);
            if (grid[i]) {
                const bit = 1 << grid[i];
                rows[r] |= bit; cols[c] |= bit; boxes[b] |= bit;
            } else {
                blanks.push([r, c, b]);
            }
        }
        let found = 0;
        function search(left) {
            if (left === 0) { found++; return; }
            let best = 0, options = 0, fewest = 10;
            for (let k = 0; k < left; k++) {
                const at = blanks[k];
                const free = ~(rows[at[0]] | cols[at[1]] | boxes[at[2]]) & 1022;
                let n = 0;
                for (let m = free; m; m &= m - 1) n++;
                if (n < fewest) { fewest = n; best = k; options = free; }
                if (n < 2) break;
            }
            const at = blanks[best];
            blanks[best] = blanks[left - 1];
            blanks[left - 1] = at;
            for (let m = options; m && found < 2; m &= m - 1) {
                const bit = m & -m;
                rows[at[0]] |= bit; cols[at[1]] |= bit; boxes[at[2]] |= bit;
                search(left - 1);
                rows[at[0]] ^= bit; cols[at[1]] ^= bit; boxes[at[2]] ^= bit;
            }
            blanks[left - 1] = blanks[best];
            blanks[best] = at;
        }
        search(blanks.length);
        return found;
    }

    // Blank cells one by one, keeping only removals that leave one solution.
    function generate(blanks: int): var {
        const grid = solution();
        let removed = 0;
        for (const i of shuffled(Array.from({ length: 81 }, (v, k) => k))) {
            if (removed >= blanks) break;
            const was = grid[i];
            grid[i] = 0;
            if (solutions(grid) === 1) removed++;
            else grid[i] = was;
        }
        return grid;
    }

    function conflicts(grid: var): var {
        const out = new Array(81).fill(false);
        for (let i = 0; i < grid.length; i++) {
            if (!grid[i]) continue;
            for (let j = i + 1; j < grid.length; j++) {
                if (grid[j] !== grid[i]) continue;
                const ri = Math.floor(i / 9), rj = Math.floor(j / 9), ci = i % 9, cj = j % 9;
                if (ri === rj || ci === cj
                    || (Math.floor(ri / 3) === Math.floor(rj / 3) && Math.floor(ci / 3) === Math.floor(cj / 3)))
                    out[i] = out[j] = true;
            }
        }
        return out;
    }

    function put(digit: int): void {
        if (selected < 0 || given[selected] || solved) return;
        const c = cells.slice();
        c[selected] = digit;
        cells = c;
        persist();
    }

    Keys.onPressed: e => {
        const k = e.key;
        if (k >= Qt.Key_0 && k <= Qt.Key_9) put(k - Qt.Key_0);
        else if (k === Qt.Key_Backspace || k === Qt.Key_Delete) put(0);
        else if (selected >= 0 && (k === Qt.Key_Left || k === Qt.Key_H)) selected = selected % 9 ? selected - 1 : selected;
        else if (selected >= 0 && (k === Qt.Key_Right || k === Qt.Key_L)) selected = selected % 9 < 8 ? selected + 1 : selected;
        else if (selected >= 0 && (k === Qt.Key_Up || k === Qt.Key_K)) selected = selected >= 9 ? selected - 9 : selected;
        else if (selected >= 0 && (k === Qt.Key_Down || k === Qt.Key_J)) selected = selected < 72 ? selected + 9 : selected;
        else return;
        e.accepted = true;
    }

    GameHeader {
        id: header
        title: "Sudoku"
        status: game.solved ? "solved!" : ""
        statusColor: Theme.success
        onRestart: game.newGame(game.level)
    }

    Row {
        spacing: Theme.xxs
        Repeater {
            model: game.levels
            delegate: DeskButton {
                required property var modelData
                width: (board.width - 2 * Theme.xxs) / 3
                text: modelData.label
                on: game.level === modelData.id
                onClicked: { header.helpOpen = false; game.newGame(modelData.id); }
            }
        }
    }

    Grid {   // 3x3 boxes, separated by the darker backdrop showing through
        id: board
        columns: 3
        spacing: Theme.xxs

        Repeater {
            model: 9
            delegate: Rectangle {
                id: box
                required property int index
                implicitWidth: inner.implicitWidth + 2 * Theme.divider
                implicitHeight: inner.implicitHeight + 2 * Theme.divider
                color: Theme.textMuted

                Grid {
                    id: inner
                    anchors.centerIn: parent
                    columns: 3
                    spacing: Theme.divider

                    Repeater {
                        model: 9
                        delegate: Rectangle {
                            id: tile
                            required property int index
                            readonly property int at: (Math.floor(box.index / 3) * 3 + Math.floor(index / 3)) * 9
                                                      + (box.index % 3) * 3 + index % 3
                            readonly property int digit: game.cells[at] ?? 0
                            readonly property bool fixed: (game.given[at] ?? 0) > 0

                            implicitWidth: game.cell
                            implicitHeight: game.cell
                            color: game.selected === at ? Theme.selection
                                 : fixed ? Theme.base : Theme.surfaceRaised

                            Text {
                                anchors.centerIn: parent
                                text: tile.digit > 0 ? tile.digit : ""
                                color: game.clashes[tile.at] ? Theme.error
                                     : tile.fixed ? Theme.text : Theme.accent
                                font.family: Theme.fontMono
                                font.weight: tile.fixed ? Theme.weightBold : Theme.weightRegular
                                font.pixelSize: Theme.fontSize
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { game.selected = tile.at; game.forceActiveFocus(); }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {   // mouse entry: 1-9 and erase, exactly as wide as the board
        width: board.width
        height: game.cell
        Repeater {
            model: 10
            delegate: Rectangle {
                id: key
                required property int index
                readonly property int digit: (index + 1) % 10
                function edge(i: int): int { return Math.round(i * (board.width + Theme.divider) / 10) }
                x: edge(index)
                width: edge(index + 1) - x - Theme.divider
                height: game.cell
                radius: Theme.radius
                color: keyArea.containsMouse ? Theme.selection : Theme.surfaceRaised

                Text {
                    anchors.centerIn: parent
                    text: key.digit ? key.digit : "×"
                    color: Theme.text
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize
                }
                MouseArea {
                    id: keyArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { game.put(key.digit); game.forceActiveFocus(); }
                }
            }
        }
    }
}
