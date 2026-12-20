// Power profile (power-profiles-daemon over D-Bus, event-driven) and "lock now".
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.theme
import qs.panels

ColumnLayout {
    Layout.fillWidth: true
    spacing: Theme.xs

    PanelHeader { title: "Power profile" }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Chip {
            glyph: Icons.profileSaver
            text: "Saver"
            on: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Chip {
            glyph: Icons.profileBalanced
            text: "Balanced"
            on: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Chip {
            visible: PowerProfiles.hasPerformanceProfile
            glyph: Icons.profilePerformance
            text: "Performance"
            on: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.lock
        label: "Lock now"
        onClicked: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/theme/generated/lock.sh"])
    }
}
