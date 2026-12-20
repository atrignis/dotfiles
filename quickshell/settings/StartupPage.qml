// What runs when Hyprland starts: autostart.lua's programs on or off, and extra
// commands. Takes effect at the next login.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property HyprState hypr

    spacing: Theme.xs

    readonly property var off: hypr.user.startup?.off ?? []
    readonly property var extra: hypr.user.startup?.extra ?? []
    readonly property var programs: [
        { id: "wallpaper",      label: "Wallpaper (awww)" },
        { id: "video",          label: "Video wallpaper" },
        { id: "hypridle",       label: "Idle: lock and screen off (hypridle)" },
        { id: "cliphist-text",  label: "Clipboard history: text" },
        { id: "cliphist-image", label: "Clipboard history: images" },
        { id: "hyprpm",         label: "Plugins: double window border" }
    ]

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    PanelHeader { title: "Startup" }
    HyprStatus { hypr: page.hypr }
    Caption { text: "Changes apply at the next login. The bar (Quickshell) always starts." }

    Repeater {
        model: page.programs
        delegate: PanelRow {
            required property var modelData
            readonly property bool runs: !page.off.includes(modelData.id)
            Layout.fillWidth: true
            enabled: !page.hypr.busy
            label: modelData.label
            detail: runs ? "On" : "Off"
            selected: runs
            onClicked: page.hypr.run(["startup", runs ? "off" : "on", modelData.id])
        }
    }

    PanelHeader { title: "Your programs" }
    Caption { visible: page.extra.length === 0; text: "None yet." }
    Repeater {
        model: page.extra
        delegate: PanelRow {
            required property string modelData
            Layout.fillWidth: true
            glyph: Icons.close
            label: modelData
            onClicked: page.hypr.run(["startup", "remove", modelData])
        }
    }
    Field {
        live: true
        id: command
        placeholder: "Command, then Enter"
        onAccepted: text => {
            if (text.trim() === "") return;
            page.hypr.run(["startup", "add", text.trim()]);
            command.clear();
        }
    }
    AppPick { onPicked: c => page.hypr.run(["startup", "add", c]) }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
        enabled: !page.hypr.busy && (page.off.length > 0 || page.extra.length > 0)
        label: "Reset this page"
        onClicked: page.hypr.run(["reset", "startup"])
    }
}
