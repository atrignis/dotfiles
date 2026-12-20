// Default applications (hypr/scripts/default-apps.sh). One run when the page
// opens and two per change.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: apps

    Layout.fillWidth: true
    spacing: Theme.xxs

    property var roles: []
    property string error: ""
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/default-apps.sh"

    function choose(role: string, id: string): void {
        if (setter.running) return;
        setter.command = ["bash", script, "set", role, id];
        setter.running = true;
    }

    Process {
        id: lister
        running: true
        command: ["bash", apps.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { apps.roles = JSON.parse(text); }
                catch (err) { apps.error = "Could not list applications."; }
            }
        }
    }
    Process {
        id: setter
        stderr: StdioCollector { id: errors }
        onExited: code => {
            apps.error = code === 0 ? "" : errors.text.trim();
            lister.running = true;
        }
    }

    component Caption: Text {
        Layout.fillWidth: true
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
        wrapMode: Text.Wrap
    }

    PanelHeader { title: "Default apps" }
    Caption { visible: apps.error !== ""; text: apps.error; color: Theme.error }
    Repeater {
        model: apps.roles
        delegate: ColumnLayout {
            id: role
            required property var modelData
            Layout.fillWidth: true
            spacing: Theme.xxs
            Caption {
                text: role.modelData.label + (role.modelData.apps.some(a => a.id === role.modelData.current) ? ""
                      : " (now: " + (role.modelData.current || "none") + ")")
            }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.xxs
                Repeater {
                    model: role.modelData.apps
                    delegate: Chip {
                        required property var modelData
                        width: name.implicitWidth + 2 * Theme.md
                        text: modelData.name
                        on: role.modelData.current === modelData.id
                        onClicked: if (!on) apps.choose(role.modelData.id, modelData.id)
                        Text { id: name; visible: false; text: parent.text; font.family: Theme.fontUi; font.pixelSize: Theme.fontSize }
                    }
                }
            }
        }
    }
}
