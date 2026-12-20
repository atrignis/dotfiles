// Lights Out, 5x5: a click flips a cell and its four neighbours; turn them all
// off. Built from random clicks on a dark board, so it can always be solved.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: game

    property var saved: null
    signal saveRequested(var state)
    property int tileSize: Theme.deskTile

    property var lights: []    // 25 bools
    property int moves: 0
    readonly property bool solved: lights.length === 25 && !lights.includes(true)

    readonly property string help: "Turn every light off. A click flips that square and the four beside it.\n\nMouse only.\n\n↻: new board."
    property alias helpOpen: header.helpOpen

    spacing: Theme.sm
    Component.onCompleted: restore()

    function restore(): void {
        if (saved && saved.lights) { lights = saved.lights; moves = saved.moves; }
        else newGame();
    }
    function persist(): void { saveRequested({ lights: lights, moves: moves }) }

    function flipped(grid: var, at: int): var {
        const c = grid.slice();
        const r = Math.floor(at / 5), col = at % 5;
        for (const [dr, dc] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]])
            if (r + dr >= 0 && r + dr < 5 && col + dc >= 0 && col + dc < 5) {
                const i = (r + dr) * 5 + col + dc;
                c[i] = !c[i];
            }
        return c;
    }
    function press(at: int): void {
        if (solved) return;
        lights = flipped(lights, at);
        moves++;
        persist();
    }
    function newGame(): void {
        let c = new Array(25).fill(false);
        while (!c.includes(true))
            for (let i = 0; i < 25; i++)
                if (Math.random() < 0.4) c = flipped(c, i);
        lights = c;
        moves = 0;
        persist();
    }

    GameHeader {
        id: header
        title: "Lights Out"
        status: game.solved ? "all off!" : game.moves + " moves"
        statusColor: game.solved ? Theme.success : Theme.textMuted
        onRestart: game.newGame()
    }

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        columns: 5
        spacing: Theme.xs
        Repeater {
            model: 25
            delegate: Rectangle {
                id: tile
                required property int index
                implicitWidth: Math.round(game.tileSize * 0.8)
                implicitHeight: implicitWidth
                radius: Theme.radius
                color: game.lights[index] ? Theme.accent : Theme.surfaceRaised
                border.width: Theme.divider
                border.color: Theme.border
                MouseArea { anchors.fill: parent; onClicked: game.press(tile.index) }
            }
        }
    }
}
