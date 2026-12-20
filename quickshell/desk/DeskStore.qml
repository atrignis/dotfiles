// What the desk widgets remember: sticky notes and games (per workspace), the
// to-do list (shared) and the pomodoro timer. One instance, inside DeskConfig.
// Saved outside the repo (Quickshell's state directory), never in git.
// Cost: a one-shot 1 s save delay after an edit, and a one-shot timer for the
// end of a running countdown. After a suspend that timer fires late.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: store

    property var notes: ({})       // workspace name -> text (mutated, no notify)
    property var todos: []         // [{ text, done }]
    property var games: ({})       // workspace name -> { kind: state } (mutated, no notify)
    property int focusMinutes: 25
    property int breakMinutes: 5
    property string phase: "focus" // "focus" or "break"
    property double endsAt: 0      // ms since epoch; 0 = not running
    property double paused: 0      // ms left when paused; 0 = a full phase
    property string error: ""      // shown by the widgets
    property bool broken: false    // unreadable file: never overwrite it

    readonly property bool running: endsAt > 0
    readonly property int minutes: phase === "focus" ? focusMinutes : breakMinutes

    function remaining(now: double): double {
        if (running) return Math.max(0, endsAt - now);
        return paused > 0 ? paused : minutes * 60000;
    }

    function setNote(name: string, text: string): void {
        if ((notes[name] ?? "") === text) return;
        notes[name] = text;
        changed();
    }

    function game(name: string, kind: string): var { return games[name]?.[kind] ?? null }
    function setGame(name: string, kind: string, state: var): void {
        if (!games[name]) games[name] = {};
        games[name][kind] = state;
        changed();
    }

    function addTodo(text: string): void {
        if (text.trim() === "") return;
        todos = todos.concat([{ text: text.trim(), done: false }]);
        changed();
    }
    function toggleTodo(index: int): void {
        todos = todos.map((t, i) => i === index ? { text: t.text, done: !t.done } : t);
        changed();
    }
    function removeTodo(index: int): void {
        todos = todos.filter((t, i) => i !== index);
        changed();
    }

    function start(): void {
        endsAt = Date.now() + remaining(Date.now());
        paused = 0;
        arm();
        changed();
    }
    function pause(): void {
        paused = remaining(Date.now());
        endsAt = 0;
        done.stop();
        changed();
    }
    function reset(): void {
        endsAt = 0;
        paused = 0;
        done.stop();
        changed();
    }
    function setPhase(name: string): void {
        phase = name;
        reset();
    }
    function adjust(delta: int): void {   // length of the current phase
        const value = Math.max(1, Math.min(120, minutes + delta));
        if (phase === "focus") focusMinutes = value;
        else breakMinutes = value;
        reset();
    }
    function finish(): void {
        const next = phase === "focus" ? "break" : "focus";
        Quickshell.execDetached(["notify-send", "-a", "Timer",
            phase === "focus" ? "Focus time is over" : "Break is over",
            next === "break" ? "Time for a break." : "Back to work."]);
        setPhase(next);
    }
    function arm(): void {
        done.interval = Math.max(1, endsAt - Date.now());
        done.restart();
    }

    function changed(): void { saveDelay.restart() }

    function serialise(): string {
        return JSON.stringify({ notes: notes, todos: todos, games: games, focusMinutes: focusMinutes,
            breakMinutes: breakMinutes, phase: phase, endsAt: endsAt, paused: paused }, null, 2) + "\n";
    }

    function save(): void {
        saveDelay.stop();
        if (!broken) file.setText(serialise());
    }

    function load(json: string): void {
        try {
            const data = JSON.parse(json);
            notes = data.notes ?? {};
            todos = data.todos ?? [];
            games = data.games ?? {};
            focusMinutes = data.focusMinutes ?? 25;
            breakMinutes = data.breakMinutes ?? 5;
            phase = data.phase === "break" ? "break" : "focus";
            endsAt = data.endsAt ?? 0;
            paused = data.paused ?? 0;
            if (running) arm();
        } catch (err) {
            broken = true;
            error = "Saved data is unreadable; changes are not saved.";
            console.warn("desk-data.json: " + err);
        }
    }

    Timer { id: saveDelay; interval: 1000; onTriggered: store.save() }
    Timer { id: done; onTriggered: store.finish() }

    Component.onDestruction: if (saveDelay.running) save()   // shell reload

    FileView {
        id: file
        path: Quickshell.statePath("desk-data.json")
        blockLoading: true     // small file; widgets must not start empty
        blockWrites: true
        printErrors: false     // missing on first run
        onLoaded: store.load(text())
        onSaveFailed: err => {
            store.error = "Could not save.";
            console.warn("desk-data.json: save failed (" + err + ")");
        }
    }
}
