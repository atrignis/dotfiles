// The Fastfetch choices (theme/fetch.json) behind the Fastfetch page. A change
// saves the file, theme/fetch.sh renders the config (so theme switches keep it),
// then fastfetch runs once for the preview. Undo is kept while the page is open.
// No timers or polling; processes run only after a change and once on open.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

Scope {
    id: model

    readonly property string themeDir: Quickshell.env("HOME") + "/.config/theme"
    readonly property string artDir: Quickshell.env("HOME") + "/.config/fastfetch"
    property var catalogue: []          // fetch-modules.json
    property var defaults: []
    property var cfg: ({})              // fetch.json
    property var history: []            // earlier cfg texts, newest last
    property bool broken: false         // fetch.json unreadable: do not overwrite it
    property bool again: false          // changed while fetch.sh was running
    property string error: ""
    property string output: ""          // preview: fastfetch without its logo, as rich text

    readonly property var rows: cfg.modules ?? defaults
    readonly property string art: cfg.art || "art.txt"

    function spec(id: string): var { return catalogue.find(m => m.id === id) ?? null }
    function label(id: string): string {
        if (id.startsWith("text-")) return "Text: " + (cfg.texts?.[id] ?? "");
        if (/^break(-|$)/.test(id)) return "Blank line";
        if (/^dots(-|$)/.test(id)) return "Colour dots";
        return cfg.rows?.[id]?.key?.trim() || (spec(id)?.label ?? id);
    }

    // `edit` changes a copy of the choices in place.
    function change(edit: var): void {
        if (broken) return;
        const before = JSON.stringify(cfg);
        const next = JSON.parse(before);
        edit(next);
        if (JSON.stringify(next) === before) return;
        history = history.concat([before]).slice(-30);
        write(next);
    }
    function write(next: var): void {
        cfg = next;
        choices.setText(JSON.stringify(next, null, 2) + "\n");
    }
    function undo(): void {
        if (broken || history.length === 0) return;
        const last = history[history.length - 1];
        history = history.slice(0, -1);
        write(JSON.parse(last));
    }
    function set(key: string, value: var): void {
        change(c => { if (value === undefined) delete c[key]; else c[key] = value; });
    }
    // one value inside an object of the choices, e.g. ("colors", "keys", "accent")
    function setIn(group: string, key: string, value: var): void {
        change(c => {
            const o = c[group] ?? {};
            if (value === undefined || value === "") delete o[key]; else o[key] = value;
            if (Object.keys(o).length) c[group] = o; else delete c[group];
        });
    }
    function setRows(list: var): void { set("modules", list) }
    function add(prefix: string): void {
        let n = 1;
        while (rows.includes(prefix + "-" + n)) n++;
        setRows(rows.concat([prefix + "-" + n]));
    }

    // a palette role name or #RRGGBB -> colour, for the preview and the swatches
    function colour(v: var, fallback: color): color {
        const roles = {
            "text": Theme.text, "text-muted": Theme.textMuted, "accent": Theme.accent,
            "border": Theme.border, "border-active": Theme.borderActive, "success": Theme.success,
            "warning": Theme.warning, "error": Theme.error, "info": Theme.info
        };
        if (typeof v !== "string") return fallback;
        return /^#[0-9a-fA-F]{6}$/.test(v) ? v : roles[v] ?? fallback;
    }

    function escapeHtml(t: string): string {
        return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;");
    }

    // The SGR colours, bold and column moves fastfetch emits -> Text.StyledText.
    function ansiHtml(src: string): string {
        const basic = [Theme.textMuted, Theme.error, Theme.success, Theme.warning,
                       Theme.info, Theme.accent, Theme.info, Theme.text];
        const lines = [];
        for (const line of src.replace(/\n+$/, "").split("\n")) {
            let out = "", col = 0, fg = "", bold = false;
            const re = /\x1b\[([0-9;?]*)([A-Za-z])|([^\x1b]+)/g;
            let m;
            while ((m = re.exec(line)) !== null) {
                if (m[3] !== undefined) {
                    let t = escapeHtml(m[3]);
                    if (fg !== "") t = "<font color=\"" + fg + "\">" + t + "</font>";
                    out += bold ? "<b>" + t + "</b>" : t;
                    col += m[3].length;
                    continue;
                }
                const p = m[1].split(";").map(Number);
                if (m[2] === "G" || m[2] === "C") {
                    const n = Math.max(0, m[2] === "G" ? p[0] - 1 - col : p[0]);
                    out += "&nbsp;".repeat(n);
                    col += n;
                    continue;
                }
                if (m[2] !== "m") continue;
                for (let i = 0; i < p.length; i++) {
                    const c = p[i];
                    if (c === 0) { fg = ""; bold = false; }
                    else if (c === 1) bold = true;
                    else if (c === 39) fg = "";
                    else if (c >= 30 && c <= 37) fg = String(basic[c - 30]);
                    else if (c >= 90 && c <= 97) fg = String(basic[c - 90]);
                    else if (c === 38 && p[i + 1] === 2) {
                        fg = "#" + p.slice(i + 2, i + 5).map(v => v.toString(16).padStart(2, "0")).join("");
                        i += 4;
                    } else if (c === 38 && p[i + 1] === 5) {
                        fg = String(basic[p[i + 2] % 8]);
                        i += 2;
                    }
                }
            }
            lines.push(out);
        }
        return lines.join("<br>");
    }

    // The art with its $1..$4 colour marks applied ($$ is a dollar sign).
    function artHtml(text: string): string {
        let fg = String(colour(cfg.colors?.logo1, Theme.accent));
        return text.replace(/\n+$/, "").split("\n").map(line => {
            let out = "";
            for (const part of line.split(/(\$[1-9$])/)) {
                if (part === "$$") out += "<font color=\"" + fg + "\">$</font>";
                else if (/^\$[1-9]$/.test(part)) fg = String(colour(cfg.colors?.["logo" + part[1]], Theme.accent));
                else if (part !== "") out += "<font color=\"" + fg + "\">" + escapeHtml(part) + "</font>";
            }
            return out;
        }).join("<br>");
    }

    function render(): void {
        if (renderer.running) again = true;
        else renderer.running = true;
    }

    FileView {
        path: model.themeDir + "/fetch-modules.json"
        onLoaded: {
            try {
                const c = JSON.parse(text());
                model.catalogue = c.modules;
                model.defaults = c.default;
            } catch (err) { console.warn("fetch-modules.json: " + err); }
        }
    }
    FileView {
        id: choices
        path: model.themeDir + "/fetch.json"
        printErrors: false              // missing until the first change
        onLoaded: {
            try { model.cfg = JSON.parse(text()); model.broken = false; }
            catch (err) {
                model.broken = true;
                model.error = "Could not read theme/fetch.json, so changes are off.";
            }
        }
        onSaved: model.render()
        onSaveFailed: err => model.error = "Saving failed (" + err + ")"
    }
    Process {
        id: renderer
        command: ["bash", model.themeDir + "/fetch.sh"]
        stderr: StdioCollector { id: errors }
        onExited: code => {
            model.error = code === 0 ? "" : errors.text.trim();
            if (model.again) {
                model.again = false;
                Qt.callLater(model.render);
            } else shot.running = true;
        }
    }
    Process {
        id: shot
        running: true
        command: ["fastfetch", "-c", model.themeDir + "/generated/fastfetch.jsonc", "--logo", "none", "--pipe", "false"]
        stdout: StdioCollector { onStreamFinished: model.output = model.ansiHtml(text) }
    }
}
