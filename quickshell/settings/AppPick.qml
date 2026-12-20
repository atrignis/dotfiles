// Search the installed applications; a click emits the app's command line.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme
import qs.panels

ColumnLayout {
    id: pick

    signal picked(command: string)

    Layout.fillWidth: true
    spacing: Theme.xxs

    readonly property var found: {
        const q = search.text.trim().toLowerCase();
        if (q === "") return [];
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay && a.name.toLowerCase().includes(q))
            .slice(0, 6);
    }
    function line(app: var): string {
        const words = Array.from(app.command)
            .map(w => /^[A-Za-z0-9_@%+=:,.\/-]+$/.test(w) ? w : "'" + w.replace(/'/g, "'\\''") + "'");
        return (app.runInTerminal ? "kitty " : "") + words.join(" ");
    }

    Field {
        id: search
        live: true
        placeholder: "Search installed apps…"
    }
    Repeater {
        model: pick.found
        delegate: PanelRow {
            required property var modelData
            Layout.fillWidth: true
            glyph: Icons.add
            label: modelData.name
            onClicked: { pick.picked(pick.line(modelData)); search.clear(); }
        }
    }
}
