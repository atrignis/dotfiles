// Lock, suspend, log out, reboot, shut down. The last three need a second
// click within 3 s (user decision 2026-11-30). Commands run only on a click.
// Timer: one-shot 3000 ms, runs only while an action is armed.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.theme

ColumnLayout {
    id: page

    signal closeRequested()

    spacing: Theme.xxs

    property string armed: ""

    readonly property var actions: [
        { id: "lock",     label: "Lock",      glyph: Icons.lock,   confirm: false },
        { id: "suspend",  label: "Suspend",   glyph: Icons.sleep,  confirm: false },
        { id: "logout",   label: "Log out",   glyph: Icons.logout, confirm: true },
        { id: "reboot",   label: "Restart",   glyph: Icons.reboot, confirm: true },
        { id: "poweroff", label: "Shut down", glyph: Icons.power,  confirm: true }
    ]

    function run(id: string): void {
        page.closeRequested();
        switch (id) {
        case "lock":     Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/theme/generated/lock.sh"]); break;
        case "suspend":  Quickshell.execDetached(["systemctl", "suspend"]); break;
        case "logout":   Hyprland.dispatch("hl.dsp.exit()"); break;   // same form as the Super+Shift+C bind
        case "reboot":   Quickshell.execDetached(["systemctl", "reboot"]); break;
        case "poweroff": Quickshell.execDetached(["systemctl", "poweroff"]); break;
        }
    }

    Timer { id: disarm; interval: 3000; onTriggered: page.armed = "" }

    PanelHeader { title: "Power" }

    Repeater {
        model: page.actions
        delegate: PanelRow {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Theme.rowLarge
            glyph: modelData.glyph
            glyphColor: page.armed === modelData.id ? Theme.error : Theme.text
            label: modelData.label
            selected: page.armed === modelData.id
            detail: page.armed === modelData.id ? "Click again" : ""
            onClicked: {
                if (modelData.confirm && page.armed !== modelData.id) {
                    page.armed = modelData.id;
                    disarm.restart();
                } else {
                    page.run(modelData.id);
                }
            }
        }
    }
}
