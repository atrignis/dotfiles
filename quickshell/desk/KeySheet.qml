// Keyboard shortcut sheet: hypr/configs/keybinds.lua, without the shortcuts
// switched off or replaced in the settings window, plus your own (hypr/user.json).
// Both files are re-read when saved. Scroll for more. Media keys are left out.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

Column {
    id: sheet

    property var binds: []    // built in: [{ keys, what, raw }]; raw: as hl.unbind wants it, "" for a loop
    property var user: ({})   // hypr/user.json
    // what the sheet shows: your own first, then the built-in ones still active
    readonly property var shown: {
        const own = user.binds ?? [];
        const gone = (user.unbind ?? []).concat(own.map(b => b.keys));
        return own.map(b => ({ keys: pretty(b.keys), what: short(b.command) }))
            .concat(binds.filter(b => !gone.includes(b.raw)));
    }
    property int tileSize: Theme.deskTile
    readonly property int textSize: tileSize > Theme.deskTile ? Theme.fontSize : Theme.fontSmall
    readonly property int rowHeight: Theme.lg + Theme.xxs
    // both columns are as wide as their longest text, so nothing is cut off
    readonly property int keysWidth: widest(keysFont, shown.map(b => b.keys))
    readonly property int whatWidth: widest(whatFont, shown.map(b => b.what))

    function widest(metrics: var, texts: var): int {
        return texts.reduce((max, t) => Math.max(max, Math.ceil(metrics.advanceWidth(t))), 0);
    }

    FontMetrics { id: keysFont; font.family: Theme.fontMono; font.pixelSize: sheet.textSize }
    FontMetrics { id: whatFont; font.family: Theme.fontUi; font.pixelSize: sheet.textSize }

    spacing: Theme.sm

    function words(name: string): string {   // fileManager, terminal
        const s = name.replace(/_/g, " ").replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase();
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    // "SUPER + SHIFT + G" -> "Super + Shift + G", like the built-in ones
    function pretty(keys: string): string {
        return keys.replace("SUPER", "Super").replace("CTRL", "Ctrl").replace("SHIFT", "Shift")
            .replace("ALT", "Alt").replace("print", "Print");
    }
    function short(command: string): string {
        return command.length > 32 ? command.slice(0, 31) + "…" : command;
    }

    function describe(action: string): string {
        const known = [
            ["dsp.exit", "Log out"], ["panel toggle screenshot", "Screenshot panel"], ["lock.sh", "Lock screen"], ["hyprpicker", "Colour picker"],
            ["menu .. \" apps", "Apps"], ["menu .. \" run", "Run command"], ["menu .. \" windows", "Window list"],
            ["menu .. \" clip", "Clipboard"], ["menu .. \" emoji", "Emoji"], ["menu .. \" math", "Math symbols"],
            ["screenshot .. \" screen", "Screenshot"], ["screenshot .. \" area", "Screenshot area"],
            ["screenshot .. \" active", "Screenshot window"], ["screenshot .. \" edit", "Screenshot, annotate"],
            ["enabled = false", "Touchpad off"], ["enabled = true", "Touchpad on"],
            ["window.close", "Close window"], ["togglesplit", "Toggle split"],
            ["window.fullscreen", "Fullscreen"], ["window.float", "Float window"],
            ["toggle_special", "Scratchpad"], ["special:", "Move to scratchpad"],
            ["\"e+1\"", "Next workspace"], ["\"e-1\"", "Previous workspace"],
            ["window.move({ workspace", "Move window to workspace"], ["focus({ workspace", "Go to workspace"],
            ["window.drag", "Drag window"], ["window.resize", "Resize window"]
        ];
        for (const [part, label] of known)
            if (action.includes(part)) return label;
        const direction = action.match(/direction = "(\w+)"/);
        if (direction) return "Focus " + direction[1];
        const command = action.match(/exec_cmd\((\w+)\)/);
        if (command) return words(command[1]);
        return action.replace(/^hl\.dsp\./, "").replace(/\(.*$/, "");
    }

    function parse(lua: string): var {
        const out = [];
        for (const line of lua.split("\n")) {
            const m = line.match(/^\s*hl\.bind\((.+?),\s*(hl\..+)\)\s*$/);
            if (!m || m[1].includes("XF86")) continue;
            const keys = m[1].replace("mainMod", "\"Super\"").replace("shiftMod", "\"Super + Shift\"")
                .replace(/\.\.\s*key\b/, "0-9").replace(/\.\./g, "").replace(/"/g, "")
                .replace("mouse:272", "left drag").replace("mouse:273", "right drag")
                .replace("mouse_down", "scroll down").replace("mouse_up", "scroll up")
                .replace("CTRL", "Ctrl").replace("SHIFT", "Shift").replace("print", "Print")
                .replace(/\s+/g, " ").trim();
            const raw = /\.\.\s*key\b/.test(m[1]) ? ""
                : (m[1].replace("mainMod", "\"SUPER\"").replace("shiftMod", "\"SUPER + SHIFT\"").match(/"[^"]*"/g) ?? [])
                    .map(s => s.slice(1, -1)).join("");
            out.push({ keys: keys, what: describe(m[2]), raw: raw });
        }
        return out;
    }

    DeskHeader { title: "Shortcuts"; detail: sheet.shown.length ? "scroll for more" : "none found" }

    ListView {
        id: list
        width: sheet.keysWidth + Theme.lg + sheet.whatWidth
        height: sheet.rowHeight * Math.round(sheet.tileSize * 6 / sheet.rowHeight)   // whole rows
        snapMode: ListView.SnapToItem
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: sheet.shown
        delegate: Item {
            id: entry
            required property var modelData
            width: list.width
            height: sheet.rowHeight

            Text {
                text: entry.modelData.keys
                color: Theme.text
                font: keysFont.font
            }
            Text {
                x: sheet.keysWidth + Theme.lg
                text: entry.modelData.what
                color: Theme.textMuted
                font: whatFont.font
            }
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/configs/keybinds.lua"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: sheet.binds = sheet.parse(text())
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/user.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { sheet.user = JSON.parse(text()); }
            catch (err) { console.warn("user.json: " + err); }
        }
    }
}
