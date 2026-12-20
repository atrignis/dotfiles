// The bar: a floating layer surface on one screen edge (Theme.barPosition: left,
// right, top or bottom), `gaps-out` (8 px) from the edges, 36 px thick, solid or
// translucent `base` (opacity.bar) with a 2 px `border` line all round.
// "Start" is the top of a vertical bar and the left of a horizontal one.
// shell.qml recreates the bar when the position changes.
// Exclusive zone: Auto (the bar's thickness); Hyprland adds the 8 px margin to it,
// so windows keep the normal outer gap from the bar.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.theme

PanelWindow {
    id: bar

    required property SysStats stats
    required property BarConfig config
    signal pageRequested(string name)   // left clicks open the system panel (shell.qml)

    readonly property bool vertical: Theme.barVertical

    anchors {
        top: Theme.barPosition !== "bottom"
        bottom: Theme.barPosition !== "top"
        left: Theme.barPosition !== "right"
        right: Theme.barPosition !== "left"
    }
    // None on the side facing the windows: it would be added to the exclusive
    // zone on top of their own outer gap (seen 2026-12-19).
    margins {
        top: Theme.barPosition !== "bottom" ? Theme.gapsOut : 0
        bottom: Theme.barPosition !== "top" ? Theme.gapsOut : 0
        left: Theme.barPosition !== "right" ? Theme.gapsOut : 0
        right: Theme.barPosition !== "left" ? Theme.gapsOut : 0
    }
    implicitWidth: Theme.barWidth
    implicitHeight: Theme.barWidth
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {   // the bar body
        anchors.fill: parent
        radius: Theme.radius
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.opacityBar)
        border.width: Theme.barEdge
        border.color: Theme.border
    }

    readonly property int inset: Theme.barEdge + Theme.xxs   // body border + 2 px

    // ---- start: settings button (distro logo), workspaces, running apps. Ends `sm`
    // before the clock; the app list scrolls if it does not fit, so it never runs
    // under the clock.
    GridLayout {
        anchors {
            top: parent.top; left: parent.left
            right: bar.vertical ? parent.right : undefined
            bottom: bar.vertical ? undefined : parent.bottom
            margins: bar.inset
        }
        width: bar.vertical ? implicitWidth : clockBox.x - Theme.sm - bar.inset
        height: bar.vertical ? clockBox.y - Theme.sm - bar.inset : implicitHeight
        flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: bar.vertical ? -1 : 1
        columns: bar.vertical ? 1 : -1
        rowSpacing: Theme.sm
        columnSpacing: Theme.sm

        BarCell {
            glyph: Icons.distro
            tipName: "Settings"
            tipText: "theme, widgets, fastfetch"
            onClicked: bar.pageRequested("settings")
        }

        BarCell {
            visible: bar.config.get("show.camera", true)
            glyph: Icons.camera
            tipName: "Capture"
            tipText: "screenshots"
            onClicked: bar.pageRequested("screenshot")
        }

        BarDivider {}

        Workspaces {
            monitor: Hyprland.monitorFor(bar.screen)
            visible: bar.config.get("show.workspaces", true)
        }

        BarDivider { visible: tasks.visible && tasks.count > 0 }

        Tasks {
            id: tasks
            monitor: Hyprland.monitorFor(bar.screen)
            visible: bar.config.get("show.tasks", true)
            Layout.fillHeight: bar.vertical
            Layout.fillWidth: !bar.vertical
            Layout.maximumHeight: bar.vertical ? contentHeight : Theme.barCell
            Layout.maximumWidth: bar.vertical ? Theme.barCell : contentWidth
        }

        Item { Layout.fillHeight: bar.vertical; Layout.fillWidth: !bar.vertical }
    }

    // ---- end: tray, status, power (red, boxed, own divider before it) ----
    GridLayout {
        anchors {
            bottom: parent.bottom; right: parent.right
            left: bar.vertical ? parent.left : undefined
            top: bar.vertical ? undefined : parent.top
            margins: bar.inset
        }
        flow: bar.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: bar.vertical ? -1 : 1
        columns: bar.vertical ? 1 : -1
        rowSpacing: Theme.sm
        columnSpacing: Theme.sm

        Tray { visible: bar.config.get("show.tray", true) }

        BarDivider {}

        Status {
            stats: bar.stats
            config: bar.config
            onPageRequested: name => bar.pageRequested(name)
        }

        BarDivider {}

        BarCell {
            visible: bar.config.get("show.power", true)
            glyph: Icons.power
            glyphColor: Theme.error
            boxed: true
            tipName: "Power"
            tipText: "lock, suspend, log out, restart, shut down"
            onClicked: bar.pageRequested("power")
        }
    }

    // ---- clock: pinned to the bar's centre = the screen's centre (equal margins at
    // both ends), not the free space between the groups (user 2026-11-30).
    // Overlaps only if one group passes ~half the bar (10+ workspaces).
    // Seven-segment digits (token font.clock) in a surface-raised box with
    // `xs` padding; dim "8"s behind the digits draw the unlit segments. A vertical
    // bar stacks hours over minutes, a horizontal one shows hh:mm.
    Rectangle {
        id: clockBox
        visible: bar.config.get("show.clock", true)
        anchors.centerIn: parent
        readonly property bool hours12: bar.config.get("clock.hours12", false)
        function format(f: string): string {
            const hour = hours12 ? (clock.date.getHours() + 11) % 12 + 1 : clock.date.getHours();
            return f.replace("hh", String(hour).padStart(2, "0")).replace("mm", Qt.formatDateTime(clock.date, "mm"));
        }
        implicitWidth: bar.vertical ? Theme.barCell : clockText.implicitWidth + 2 * Theme.xs
        implicitHeight: bar.vertical ? clockText.implicitHeight + 2 * Theme.xs : Theme.barCell
        radius: Theme.radius
        color: Theme.surfaceRaised
        border.width: Theme.divider
        border.color: clockArea.containsMouse ? Theme.borderActive : Theme.border

        readonly property string tipName: Qt.formatDateTime(clock.date, "dddd d MMMM yyyy")
        readonly property string tipText: "click for calendar"

        Column {
            id: clockText
            anchors.centerIn: parent
            spacing: Theme.xs
            Repeater {
                model: bar.vertical ? ["hh", "mm"] : ["hh:mm"]
                Item {
                    id: pair
                    required property string modelData
                    implicitWidth: ghost.implicitWidth
                    implicitHeight: ghost.implicitHeight
                    Text {   // unlit segments
                        id: ghost
                        text: bar.vertical ? "88" : "88:88"
                        color: Theme.textMuted
                        opacity: Theme.fontClock.startsWith("DSEG") ? 0.1 : 0   // ghost segments
                        font.family: Theme.fontClock
                        font.pixelSize: Theme.fontClockSize
                        font.weight: Theme.weightBold   // 1 px segments at Regular are too thin
                    }
                    Text {
                        text: clockBox.format(pair.modelData)
                        color: Theme.text
                        font.family: Theme.fontClock
                        font.pixelSize: Theme.fontClockSize
                        font.weight: Theme.weightBold   // 1 px segments at Regular are too thin
                    }
                }
            }
        }

        MouseArea {
            id: clockArea
            anchors.fill: parent
            hoverEnabled: true
            onContainsMouseChanged: BarTip.hover(clockBox, clockArea.containsMouse)
            onPressed: BarTip.hide()
            onClicked: bar.pageRequested("calendar")
        }
    }
}
