// Keyboard shortcuts: search, switch one off, add your own. keybinds.lua itself
// is never changed; changes go to configs/user.lua.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels
import qs.desk

ColumnLayout {
    id: page

    required property HyprState hypr

    spacing: Theme.xxs

    readonly property var own: hypr.user.binds ?? []
    readonly property var off: hypr.user.unbind ?? []
    property var mods: ["SUPER"]
    readonly property string keys: {
        const k = key.text.trim();
        if (k === "") return "";
        const order = ["SUPER", "CTRL", "SHIFT", "ALT"].filter(m => mods.includes(m));
        return order.concat([k]).join(" + ");
    }
    function same(a: string, b: string): bool { return a.replace(/ /g, "").toLowerCase() === b.replace(/ /g, "").toLowerCase() }
    readonly property var clash: keys === "" ? null : source.binds.find(b => b.raw !== "" && same(b.raw, keys)) ?? null
    readonly property var shown: {
        const q = search.text.trim().toLowerCase();
        return source.binds.filter(b => (b.keys + " " + b.what).toLowerCase().includes(q));
    }
    function add(command: string): void {
        if (keys === "" || command.trim() === "") return;
        // an existing combination must be written exactly as it is bound
        hypr.run(["bind", "add", clash ? clash.raw : keys, command.trim()]);
    }

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    KeySheet { id: source; visible: false }   // only its parser and file watcher

    PanelHeader { title: "Shortcuts" }
    HyprStatus { hypr: page.hypr }

    PanelHeader { title: "Yours" }
    Caption { visible: page.own.length === 0; text: "None yet." }
    Repeater {
        model: page.own
        delegate: PanelRow {
            required property var modelData
            Layout.fillWidth: true
            glyph: Icons.close
            label: modelData.keys + "  →  " + modelData.command
            onClicked: page.hypr.run(["bind", "remove", modelData.keys])
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: ["SUPER", "CTRL", "SHIFT", "ALT"]
            delegate: Chip {
                required property string modelData
                Layout.fillWidth: false
                Layout.preferredWidth: Theme.xl * 3
                text: modelData.charAt(0) + modelData.slice(1).toLowerCase()
                on: page.mods.includes(modelData)
                onClicked: page.mods = on ? page.mods.filter(m => m !== modelData) : page.mods.concat([modelData])
            }
        }
        Field { id: key; live: true; placeholder: "Key: G, F5, print…" }
    }
    Caption {
        visible: page.keys !== ""
        color: page.clash ? Theme.warning : Theme.textMuted
        text: page.clash ? page.keys + " replaces: " + page.clash.what : page.keys + " is free in keybinds.lua"
    }
    Field {
        id: command
        live: true
        placeholder: "Command, then Enter"
        onAccepted: text => page.add(text)
    }
    AppPick { onPicked: c => page.add(c) }

    PanelHeader { title: "Built in" }
    Field { id: search; live: true; placeholder: "Search shortcuts…" }
    Repeater {
        model: page.shown
        delegate: PanelRow {
            required property var modelData
            readonly property bool isOff: page.off.includes(modelData.raw)
            Layout.fillWidth: true
            enabled: modelData.raw !== "" && !page.hypr.busy
            label: modelData.keys + "  —  " + modelData.what
            detail: modelData.raw === "" ? "fixed" : isOff ? "Off" : "On"
            selected: isOff
            onClicked: page.hypr.run(["unbind", isOff ? "remove" : "add", modelData.raw])
        }
    }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
        enabled: !page.hypr.busy && (page.own.length > 0 || page.off.length > 0)
        label: "Reset this page"
        onClicked: page.hypr.run(["reset", "keybinds"])
    }
}
