// The theme's current choices and the one way to change them, shared by the
// settings window's Appearance, Windows and Bar pages. A change runs
// `theme/switch.sh ... --live` detached. No polling: current.json, accents.json
// and the wallpaper index are read once and re-read when current.json changes.
// Timer: one-shot 20 s, runs only after a change, clears the "applying" state if
// switch.sh never rewrites current.json (e.g. it failed).
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: state

    readonly property string themeDir: Quickshell.env("HOME") + "/.config/theme"
    property var current: ({})
    property var accents: []      // [{ name, hue }]
    property var wallpapers: []   // index.json entries
    property bool busy: false
    property string error: ""     // last failure from switch.sh

    // Hue of the current wallpaper (index.json); null for none or grey.
    readonly property var wallpaperHue: wallpapers.find(w => w.source === current.wallpaper)?.hue ?? null
    readonly property bool followsWallpaper: wallpaperHue !== null && current.accent === "hue:" + wallpaperHue

    // `live`: which of switch.sh's live steps to run (default all); "" for none.
    function apply(args: var, live: var): void {
        if (busy) return;
        busy = true;
        error = "";
        failsafe.restart();
        Quickshell.execDetached(["bash", themeDir + "/switch.sh"].concat(args,
            live === undefined ? ["--live"] : live === "" ? [] : ["--live=" + live]));
    }

    // OKLCH -> sRGB, for swatch previews only (palette.sh picks the real accent L/C).
    function swatch(hue: real): color {
        const a = 0.1 * Math.cos(hue * Math.PI / 180), b = 0.1 * Math.sin(hue * Math.PI / 180), L = 0.75;
        const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3);
        const m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3);
        const s = Math.pow(L - 0.0894841775 * a - 1.2914855480 * b, 3);
        const lin = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s];
        const c = lin.map(x => {
            x = Math.max(0, Math.min(1, x));
            return x <= 0.0031308 ? 12.92 * x : 1.055 * Math.pow(x, 1 / 2.4) - 0.055;
        });
        return Qt.rgba(c[0], c[1], c[2], 1);
    }

    Timer { id: failsafe; interval: 20000; onTriggered: state.busy = false }

    FileView {
        path: state.themeDir + "/current.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { state.current = JSON.parse(text()); state.busy = false; }
            catch (err) { console.warn("current.json: " + err); }
        }
    }
    FileView {   // written by switch.sh when a live run fails
        path: state.themeDir + "/cache/switch-error"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            state.error = text().trim();
            if (state.error !== "") state.busy = false;
        }
    }
    FileView {
        path: state.themeDir + "/accents.json"
        onLoaded: {
            try {
                const o = JSON.parse(text());
                state.accents = Object.keys(o).filter(k => k[0] !== "$")
                    .map(k => ({ name: k, hue: o[k] === "reference" ? 165 : o[k] }));   // reference = green, hue estimated
            } catch (err) { console.warn("accents.json: " + err); }
        }
    }
    FileView {
        path: state.themeDir + "/cache/wallpapers/index.json"
        watchChanges: true   // wallcache.sh prepare rewrites it
        onFileChanged: reload()
        onLoaded: {
            try { state.wallpapers = JSON.parse(text()); }
            catch (err) { console.warn("wallpaper index: " + err); }
        }
    }
}
