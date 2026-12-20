// The one system-panel window. Created by a LazyLoader in shell.qml only while a
// page is open; closing destroys it (and with it any Wi-Fi scan or usage timer).
//
// The window is fixed: the full free height, transparent, and its input mask is
// only the frame, so clicks on the empty part reach the windows below.
// Beside a vertical bar the frame sits at the bottom (next to the status icons),
// at the top for the capture page (next to its button) or, for the calendar,
// in the vertical centre (next to the clock). Under or over a horizontal bar it
// sits against the bar: left for the capture page, centred for the calendar,
// right otherwise. A shrinking page (e.g. fewer Wi-Fi networks) therefore keeps
// its anchored edge in place (user report 2026-11-30).
//
// Double border 2/3/2 (design-language.md 4). Solid `surface`: no Hyprland blur
// rule exists for layer surfaces yet, so the design's solid fallback applies.
// Closes on Escape, on a click outside (HyprlandFocusGrab), or from the bar.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.theme
import qs.bar

PanelWindow {
    id: panel

    required property string page
    required property SysStats stats
    required property var barWindows       // clicks on the bar do not close the panel
    signal closeRequested()
    signal pageRequested(string name)

    readonly property int frameWidth: Theme.borderOuter + Theme.borderGap + Theme.borderInner

    anchors {
        top: true
        bottom: true
        // neither side: the compositor centres the window
        left: Theme.barVertical ? Theme.barPosition === "left" : panel.atStart
        right: Theme.barVertical ? Theme.barPosition === "right"
                                 : !panel.atStart && panel.page !== "calendar"
    }
    margins { left: Theme.gapsOut; right: Theme.gapsOut; top: Theme.gapsOut; bottom: Theme.gapsOut }
    exclusionMode: ExclusionMode.Normal    // sit beside the bar's exclusive zone
    exclusiveZone: 0
    implicitWidth: Theme.panelWidth
    color: "transparent"
    mask: Region { item: frame }

    WlrLayershell.namespace: "qs-panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    HyprlandFocusGrab {
        active: true
        windows: [panel].concat(Array.from(panel.barWindows))
        onCleared: panel.closeRequested()
    }

    FontMetrics { id: tabFont; font.family: Theme.fontUi; font.pixelSize: Theme.fontSize }

    // Tabs for the pages the status icons open. The calendar (clock), power and
    // capture each stand alone, without tabs.
    readonly property bool atStart: page === "screenshot"   // its button starts the bar
    readonly property var tabs: [
        { id: "network",   glyph: Icons.wifiLevels[4], label: "Network" },
        { id: "bluetooth", glyph: Icons.btOn,          label: "Bluetooth" },
        { id: "audio",     glyph: Icons.volHigh,       label: "Audio" },
        { id: "system",    glyph: Icons.cpu,           label: "System" }
    ]

    Rectangle {   // frame: outer line + gap
        id: frame
        width: parent.width
        height: Math.min(parent.height, Math.min(Theme.panelMaxHeight,
                         content.implicitHeight + 2 * (panel.frameWidth + Theme.panelPadding)))
        // next to the bar item that opened it
        y: !Theme.barVertical ? (Theme.barPosition === "top" ? 0 : parent.height - height)
           : panel.page === "calendar" ? Math.round((parent.height - height) / 2)
           : panel.atStart ? 0 : parent.height - height
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.borderOuter
        border.color: Theme.border

        Rectangle {   // inner line + surface
            anchors { fill: parent; margins: Theme.borderOuter + Theme.borderGap }
            radius: Math.max(0, Theme.radius - Theme.borderOuter - Theme.borderGap)
            color: Theme.surface
            border.width: Theme.borderInner
            border.color: Theme.borderActive
            clip: true

            focus: true
            Keys.onEscapePressed: panel.closeRequested()

            ColumnLayout {
                id: content
                anchors {
                    left: parent.left; right: parent.right; top: parent.top
                    margins: Theme.borderInner + Theme.panelPadding
                }
                spacing: Theme.md

                RowLayout {   // page tabs, each as wide as its label needs
                    visible: panel.tabs.some(t => t.id === panel.page)
                    Layout.fillWidth: true
                    spacing: Theme.xxs
                    Repeater {
                        model: panel.tabs
                        delegate: PanelRow {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitWidth: Theme.barCell
                            // glyph, label, two side margins and the gap between
                            Layout.preferredWidth: Theme.icon + 3 * Theme.sm
                                + Math.ceil(tabFont.advanceWidth(modelData.label))
                            glyph: modelData.glyph
                            label: modelData.label
                            selected: panel.page === modelData.id
                            onClicked: panel.pageRequested(modelData.id)
                        }
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    sourceComponent: panel.page === "calendar" ? calendarPage
                                   : panel.page === "audio" ? audioPage
                                   : panel.page === "network" ? networkPage
                                   : panel.page === "bluetooth" ? bluetoothPage
                                   : panel.page === "system" ? systemPage
                                   : panel.page === "screenshot" ? screenshotPage
                                   : panel.page === "power" ? powerPage : null
                }
            }
        }
    }

    Component { id: calendarPage;  CalendarPage {} }
    Component { id: audioPage;     AudioPage {} }
    Component { id: networkPage;   NetworkPage {} }
    Component { id: bluetoothPage; BluetoothPage { onCloseRequested: panel.closeRequested() } }
    Component { id: systemPage;    SystemPage { stats: panel.stats } }
    Component { id: screenshotPage; ScreenshotPage { onCloseRequested: panel.closeRequested() } }
    Component { id: powerPage;     PowerPage { onCloseRequested: panel.closeRequested() } }
}
