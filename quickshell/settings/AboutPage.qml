// System summary, maintenance actions, and reset/undo for everything this window
// changes. One fastfetch run when the page opens.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme
import qs.panels
import qs.bar

ColumnLayout {
    id: page

    required property ThemeState theme
    required property HyprState hypr
    required property BarConfig barConfig

    spacing: Theme.xs

    readonly property string home: Quickshell.env("HOME")
    property string info: ""
    property string check: ""
    property string armed: ""      // the reset waiting for its second click

    function confirm(id: string): bool {
        if (armed !== id) { armed = id; return false; }
        armed = "";
        return true;
    }

    Process {
        running: true
        command: ["fastfetch", "-c", "none", "--logo", "none", "--pipe", "true",
                  "-s", "OS:Host:Kernel:Uptime:Packages:WM:CPU:GPU:Memory:Swap:Disk:Display"]
        stdout: StdioCollector { onStreamFinished: page.info = text.trim() }
    }
    Process {
        id: verify
        command: ["bash", "-c", "Hyprland --verify-config -c \"$HOME/.config/hypr/hyprland.lua\" 2>&1 | sed -n '/Config parsing result/,$p' | tail -n +2"]
        stdout: StdioCollector { onStreamFinished: page.check = text.trim() || "No problems found." }
    }

    component Action: PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
    }

    PanelHeader { title: "About" }
    Text {
        Layout.fillWidth: true
        text: page.info
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Theme.text
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSmall
    }

    PanelHeader { title: "Maintenance" }
    HyprStatus { hypr: page.hypr }
    Action { label: "Reload the bar and this window"; onClicked: Quickshell.reload(true) }
    Action { label: "Reload Hyprland"; onClicked: Quickshell.execDetached(["hyprctl", "reload"]) }
    Action { glyph: Icons.check; label: "Check the Hyprland config"; onClicked: verify.running = true }
    Text {
        Layout.fillWidth: true
        visible: page.check !== ""
        text: page.check
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
        color: Theme.textMuted
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSmall
    }
    Action {
        glyph: Icons.folder
        label: "Open the config folder"
        onClicked: Quickshell.execDetached(["kitty", "-T", "yazi", "yazi", page.home + "/.config"])
    }
    Action {
        glyph: Icons.terminal
        label: "Show the shell log"
        onClicked: Quickshell.execDetached(["kitty", "--hold", "qs", "log"])
    }

    PanelHeader { title: "Undo and reset" }
    Action { label: "Undo last Hyprland change"; enabled: !page.hypr.busy; onClicked: page.hypr.run(["undo"]) }
    Action {
        label: "Undo last theme change"
        enabled: !page.theme.busy
        onClicked: page.theme.apply(["--rollback"])
    }
    Action {
        label: page.armed === "hypr" ? "Click again to reset Hyprland settings" : "Reset all Hyprland, idle, startup and shortcut settings"
        enabled: !page.hypr.busy
        onClicked: if (page.confirm("hypr")) page.hypr.run(["reset-all"])
    }
    Action {
        label: page.armed === "theme" ? "Click again to reset looks" : "Reset gaps, borders, motion, notifications and Kitty"
        enabled: !page.theme.busy
        onClicked: if (page.confirm("theme")) page.theme.apply(["--reset-tokens"])
    }
    Action {
        label: page.armed === "bar" ? "Click again to reset the bar" : "Reset what the bar shows"
        onClicked: if (page.confirm("bar")) page.barConfig.write({})
    }
}
