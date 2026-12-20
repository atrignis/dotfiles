// Every colour, font, size and timing in quickshell/ comes from here.
// Values are rendered from theme/templates/quickshell.json and watched, so a theme
// switch applies without a shell reload. Event-driven: no timer, no process.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Names: no property may start with "on" + capital letter (QML reads it as a signal handler).
Singleton {
    FileView {
        id: file
        path: Quickshell.shellDir + "/../theme/generated/quickshell.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var d: JSON.parse(file.text())

    // Colour roles
    readonly property color base: d.base
    readonly property color surface: d.surface
    readonly property color surfaceRaised: d.surfaceRaised
    readonly property color border: d.border
    readonly property color borderActive: d.borderActive
    readonly property color text: d.text
    readonly property color textMuted: d.textMuted
    readonly property color accent: d.accent
    readonly property color textOnAccent: d.textOnAccent
    readonly property color selection: d.selection
    readonly property color success: d.success
    readonly property color warning: d.warning
    readonly property color error: d.error
    readonly property color info: d.info

    // Fonts (px sizes)
    readonly property string fontUi: d.fontUi
    readonly property string fontMono: d.fontMono
    readonly property string fontIcon: d.fontIcon
    readonly property string fontClock: d.fontClock
    readonly property string fontArabic: d.fontArabic
    readonly property string fontVerseArabic: d.fontVerseArabic   // desk verse widget only
    readonly property string fontVerseLatin: d.fontVerseLatin
    readonly property int fontSmall: d.fontSmall
    readonly property int fontSize: d.fontSize
    readonly property int fontTitle: d.fontTitle
    readonly property int fontDisplay: d.fontDisplay
    readonly property int fontClockSize: d.fontClockSize
    readonly property int weightRegular: d.weightRegular
    readonly property int weightMedium: d.weightMedium
    readonly property int weightSemibold: d.weightSemibold
    readonly property int weightBold: d.weightBold

    // Shape and borders
    readonly property int radius: d.radius
    readonly property int borderInner: d.borderInner
    readonly property int borderGap: d.borderGap
    readonly property int borderOuter: d.borderOuter
    readonly property int barEdge: d.barEdge
    readonly property int divider: d.divider
    readonly property int focusLine: d.focusLine

    // Spacing steps
    readonly property int xxs: d.xxs
    readonly property int xs: d.xs
    readonly property int sm: d.sm
    readonly property int md: d.md
    readonly property int lg: d.lg
    readonly property int xl: d.xl

    // Layout
    // top, bottom, left or right (older rendered files have no key)
    readonly property string barPosition: d.barPosition ?? "left"
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    readonly property int barWidth: d.barWidth            // thickness, either way
    readonly property int barCell: d.barCell
    readonly property int icon: d.icon
    readonly property int row: d.row
    readonly property int rowLarge: d.rowLarge
    readonly property int panelPadding: d.panelPadding
    readonly property int panelMaxHeight: d.panelMaxHeight
    readonly property int panelWidth: d.panelWidth
    // settings window (older rendered files have no keys)
    readonly property int settingsWidth: d.settingsWidth ?? 820
    readonly property int settingsHeight: d.settingsHeight ?? 600
    readonly property int settingsSidebar: d.settingsSidebar ?? 168
    readonly property int settingsContent: d.settingsContent ?? 600
    readonly property int gapsOut: d.gapsOut
    readonly property int deskBlock: d.deskBlock
    readonly property int deskTile: d.deskTile

    // Opacity and motion (ms)
    readonly property real opacityBar: d.opacityBar
    readonly property real opacityPanel: d.opacityPanel
    readonly property bool motionEnabled: d.motionEnabled
    readonly property int motionFast: d.motionFast
    readonly property int motionNormal: d.motionNormal
}
