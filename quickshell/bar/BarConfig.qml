// What the bar shows: quickshell/bar.json, only the values that differ from the
// defaults (settings window, Bar page). Watched; no timers or processes. One
// instance in shell.qml, passed to the bar and the settings window.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: config

    property var values: ({})
    property bool broken: false     // unreadable: do not overwrite it

    function get(key: string, fallback: var): var { return values[key] ?? fallback }
    function write(next: var): void {
        if (broken) return;
        values = next;
        file.setText(JSON.stringify(next, null, 2) + "\n");
    }
    function set(key: string, value: var): void {
        const next = Object.assign({}, values);
        if (value === undefined) delete next[key]; else next[key] = value;
        write(next);
    }
    function reset(keys: var): void {
        const next = Object.assign({}, values);
        for (const k of keys) delete next[k];
        if (JSON.stringify(next) !== JSON.stringify(values)) write(next);
    }

    FileView {
        id: file
        path: Quickshell.shellPath("bar.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { config.values = JSON.parse(text()); config.broken = false; }
            catch (err) { config.broken = true; console.warn("bar.json: " + err); }
        }
    }
}
