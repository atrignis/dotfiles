pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Desk widget settings. One instance, made in shell.qml and passed to Desk and
// (through Panel) to panels/WidgetsPage.qml, like SysStats.
//
// desk.json is watched (hand edits apply on save) and rewritten by the panel:
//   { "enabled": true, "default": ["clock"], "workspaces": { "2": ["clock","2048"], "5": [] },
//     "positions": { "default": { "clock": "top-left" }, "2": { "2048": "center" } },
//     "corner": "bottom-right", "stack": "row",
//     "sizes": { "note": "large" }, "clockDate": true,
//     "pictures": "pictures", "verses": "both" }
// Workspace keys are workspace names; a key that is absent uses "default".
// A widget's position is: positions[workspace], else positions.default, else
// "corner". Widgets sharing a position are arranged by "stack".
// A single string ("clock", "none") is still accepted. No timers, no processes:
// the file is written only on a click in the panel.
Scope {
    id: config

    // `short` fits the panel's screen map; `keys` marks widgets that take typing.
    readonly property var kinds: [
        { id: "clock", label: "Clock", short: "Clock", keys: false, game: false },
        { id: "note", label: "Note", short: "Note", keys: true, game: false },
        { id: "todo", label: "To-do", short: "To-do", keys: true, game: false },
        { id: "timer", label: "Timer", short: "Timer", keys: false, game: false },
        { id: "keys", label: "Shortcuts", short: "Keys", keys: false, game: false },
        { id: "picture", label: "Picture", short: "Picture", keys: false, game: false, sized: false },
        { id: "verse", label: "Quote", short: "Quote", keys: false, game: false },
        { id: "2048", label: "2048", short: "2048", keys: true, game: true },
        { id: "mines", label: "Mines", short: "Mines", keys: true, game: true },
        { id: "sudoku", label: "Sudoku", short: "Sudoku", keys: true, game: true },
        { id: "fifteen", label: "15-puzzle", short: "15", keys: true, game: true },
        { id: "lights", label: "Lights Out", short: "Lights", keys: false, game: true }
    ]
    readonly property DeskStore store: DeskStore {}
    // Screen positions, row by row (the panel draws them as a 3x3 map).
    readonly property var positions: ["top-left", "top", "top-right", "left", "center", "right",
                                      "bottom-left", "bottom", "bottom-right"]
    readonly property var sizes: ["small", "medium", "large"]

    property bool enabled: true
    property var fallback: ["clock"]
    property var perWorkspace: ({})
    property string corner: "bottom-right"
    property var placed: ({})              // scope -> { kind: position }
    property string stack: "row"           // "row" (side by side) or "column"
    property var sizeOf: ({})              // kind -> "small" | "medium" | "large"
    property bool clockDate: true
    property string pictures: "pictures"   // which folder the picture widget shows
    property string verses: "both"         // "both", "ar" or "en"
    readonly property var pictureFolders: ({
        "pictures": Quickshell.env("HOME") + "/Pictures",
        "screenshots": Quickshell.env("HOME") + "/Pictures/Screenshots",
        "wallpapers": Quickshell.env("HOME") + "/.config/wallpapers"
    })
    property bool broken: false            // unparsable desk.json: never overwrite it

    function sizeFor(kind: string): string { return sizeOf[kind] ?? "medium" }
    // The unit every widget but the clock is built from.
    function tileFor(kind: string): int {
        const size = sizeFor(kind);
        return size === "small" ? Theme.deskTile - Theme.sm
             : size === "large" ? Theme.deskTile + Theme.md : Theme.deskTile;
    }
    readonly property int clockBlock: sizeFor("clock") === "small" ? Theme.deskBlock - Theme.xs
                                    : sizeFor("clock") === "large" ? Theme.deskBlock + Theme.xs : Theme.deskBlock

    function setSize(kind: string, size: string): void {
        if (broken) return;
        const all = Object.assign({}, sizeOf);
        all[kind] = size;
        sizeOf = all;
        save();
    }

    // session state, gone on Quickshell restart
    property bool hidden: false
    property var closed: ({})     // "workspace/kind" -> true

    // Known widget ids only, no duplicates, order kept.
    function clean(value: var): var {
        const list = Array.isArray(value) ? value : [value];
        return list.filter((id, i) => list.indexOf(id) === i && kinds.some(k => k.id === id));
    }

    // Configured list for a scope; "" is the default.
    function listFor(name: string): var {
        return name !== "" && perWorkspace[name] !== undefined ? perWorkspace[name] : fallback;
    }

    function visibleFor(name: string): var {
        if (!enabled || hidden || name === "") return [];
        return listFor(name).filter(id => !closed[name + "/" + id]);
    }

    // Scope "" or "default" is the default.
    function positionFor(name: string, kind: string): string {
        return placed[name || "default"]?.[kind] ?? placed["default"]?.[kind] ?? corner;
    }

    function setPosition(name: string, kind: string, position: string): void {
        if (broken) return;
        const all = Object.assign({}, placed);
        const scope = name || "default";
        all[scope] = Object.assign({}, all[scope]);
        all[scope][kind] = position;
        placed = all;
        save();
    }

    // Drop a workspace's own list and positions.
    function useDefault(name: string): void {
        if (broken || name === "") return;
        const all = Object.assign({}, placed);
        delete all[name];
        placed = all;
        setList(name, null);
    }

    function takesKeys(kind: string): bool {
        return kinds.some(k => k.id === kind && k.keys);
    }

    function close(name: string, kind: string): void {
        const c = Object.assign({}, closed);
        c[name + "/" + kind] = true;
        closed = c;
    }

    function reopen(): void { closed = {} }

    // Panel edits. Every one rewrites desk.json.
    function set(key: string, value: var): void {
        if (broken) return;
        config[key] = value;
        save();
    }

    // list = null removes the workspace's own list (back to the default).
    function setList(name: string, list: var): void {
        if (broken) return;
        if (name === "") {
            fallback = list ?? [];
        } else {
            const all = Object.assign({}, perWorkspace);
            if (list === null) delete all[name];
            else all[name] = list;
            perWorkspace = all;
        }
        closed = {};   // a widget just switched on must show
        save();
    }

    function save(): void { file.setText(serialise()) }

    function serialise(): string {
        return JSON.stringify({
            enabled: enabled, "default": fallback, workspaces: perWorkspace,
            positions: placed, corner: corner, stack: stack,
            sizes: sizeOf, clockDate: clockDate, pictures: pictures, verses: verses
        }, null, 2) + "\n";
    }

    // Qt's JS engine has no Object.fromEntries: build objects with loops.
    function load(json: string): void {
        try {
            const cfg = JSON.parse(json);
            const all = {};
            for (const [name, value] of Object.entries(cfg.workspaces ?? {}))
                all[name] = clean(value);
            const places = {};
            for (const [scope, byKind] of Object.entries(cfg.positions ?? {})) {
                places[scope] = {};
                for (const [kind, position] of Object.entries(byKind ?? {}))
                    if (positions.includes(position)) places[scope][kind] = position;
            }
            enabled = cfg.enabled ?? true;
            fallback = clean(cfg.default ?? []);
            perWorkspace = all;
            placed = places;
            corner = positions.includes(cfg.corner) ? cfg.corner : "bottom-right";
            stack = cfg.stack === "column" ? "column" : "row";
            const chosenSizes = {};
            for (const kind of kinds) {   // clockSize/gameSize: older files
                const size = cfg.sizes?.[kind.id]
                    ?? (kind.id === "clock" ? cfg.clockSize : kind.game ? cfg.gameSize : undefined);
                if (sizes.includes(size)) chosenSizes[kind.id] = size;
            }
            sizeOf = chosenSizes;
            clockDate = cfg.clockDate ?? true;
            pictures = pictureFolders[cfg.pictures] ? cfg.pictures : "pictures";
            verses = ["ar", "en"].includes(cfg.verses) ? cfg.verses : "both";
            broken = false;
        } catch (err) {
            broken = true;
            console.warn("desk.json: " + err + " (keeping the previous settings)");
        }
    }

    FileView {
        id: file
        path: Quickshell.shellPath("desk.json")
        watchChanges: true
        onFileChanged: reload()
        onSaveFailed: err => console.warn("desk.json: save failed (" + err + ")")
        onLoaded: config.load(text())
    }
}
