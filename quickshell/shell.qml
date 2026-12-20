//@ pragma Env QT_SCALE_FACTOR=1.0
//@ pragma Env QT_LOGGING_RULES=qt.qpa.wayland.textinput=false
// ^ silences Qt text-input-v3 "disableSurface ... 0x0 is focused" warnings, logged on
//   every focus change between the bar and the panel (harmless; seen 2026-11-30).
// Quickshell entry point: one bar per screen, one shared SysStats, the system
// panel (only while `page` is set) and the settings window (only while `section`
// is set), both behind a LazyLoader.
// IPC for key binds: `qs ipc call panel toggle network`, `qs ipc call panel close`,
// `qs ipc call settings toggle`, `qs ipc call settings open fonts`.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.bar
import qs.desk
import qs.panels
import qs.settings
import qs.theme

Scope {
    id: root

    property string page: ""      // panel: "", calendar, audio, network, bluetooth, system, screenshot, power
    property string section: ""   // settings window: "" = closed, else a SettingsWindow page
    property string lastSection: "colours"
    onSectionChanged: if (section !== "") { lastSection = section; page = ""; }

    // "settings" is the bar's button: the window, on the section used last.
    // the screen a panel opens on: the clicked bar's, or the compositor's choice
    property ShellScreen panelScreen: null

    function request(name: string, screen: ShellScreen): void {
        if (name === "settings")
            section = section === "" ? lastSection : "";
        else {
            const open = page === name && panelScreen === screen;
            panelScreen = screen;
            page = open ? "" : name;
        }
    }

    SysStats { id: sysStats }

    DeskConfig { id: widgetSettings }
    BarConfig { id: barSettings }   // what the bar shows (bar.json)
    Desk { config: widgetSettings }   // widgets on empty workspaces (desk/, desk.json)
    VideoWall {}   // pauses the video wallpaper unless the desktop is visible (on AC)

    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.request(name, null) }
        function close(): void { root.page = "" }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { root.request("settings", null) }
        function open(name: string): void { root.section = name }
    }

    Variants {
        id: bars
        // the position is part of each entry: changing it recreates the bars
        model: Quickshell.screens.map(s => ({ screen: s, position: Theme.barPosition }))
        delegate: Bar {
            required property var modelData
            screen: modelData.screen
            stats: sysStats
            config: barSettings
            onPageRequested: name => root.request(name, modelData.screen)
        }
    }

    LazyLoader {
        active: root.page !== ""
        Panel {
            screen: root.panelScreen
                ?? Quickshell.screens.find(s => Hyprland.monitorFor(s) === Hyprland.focusedMonitor)
                ?? Quickshell.screens[0]
            page: root.page
            stats: sysStats
            barWindows: bars.instances
            onCloseRequested: root.page = ""
            onPageRequested: name => root.page = name
        }
    }

    LazyLoader {
        active: root.section !== ""
        SettingsWindow {
            section: root.section
            deskConfig: widgetSettings
            barConfig: barSettings
            onSectionRequested: name => root.section = name
            onCloseRequested: root.section = ""
        }
    }
}
