// The settings window: sidebar of sections, one page at a time. An ordinary
// (floating) window created by a LazyLoader in shell.qml only while open; only
// the chosen page exists. hypr/configs/wrules.lua floats and centres it by title.
// Closes on Escape or like any window. No timers or processes of its own.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.theme
import qs.panels
import qs.desk
import qs.bar

FloatingWindow {
    id: win

    required property string section
    required property DeskConfig deskConfig
    required property BarConfig barConfig
    signal sectionRequested(string name)
    signal closeRequested()

    title: "Desktop settings"
    implicitWidth: Theme.settingsWidth
    implicitHeight: Theme.settingsHeight
    minimumSize: Qt.size(Theme.settingsSidebar + Theme.panelWidth, Theme.panelWidth)
    color: Theme.surface
    onClosed: win.closeRequested()

    // an entry without an id is a group title
    readonly property var entries: [
        { label: "Appearance" },
        { id: "colours",   label: "Colours",   glyph: Icons.palette },
        { id: "wallpaper", label: "Wallpaper", glyph: Icons.image },
        { id: "fonts",     label: "Fonts",     glyph: Icons.font },
        { id: "cursor",    label: "Cursor",    glyph: Icons.cursor },
        { label: "Desktop" },
        { id: "windows",   label: "Windows",   glyph: Icons.windowFrame },
        { id: "behaviour", label: "Behaviour", glyph: Icons.tiling },
        { id: "displays",  label: "Displays",  glyph: Icons.monitor },
        { id: "bar",       label: "Bar",       glyph: Icons.barLayout },
        { id: "widgets",   label: "Widgets",   glyph: Icons.widgets },
        { id: "notifications", label: "Notifications", glyph: Icons.bell },
        { id: "power",     label: "Power and lock", glyph: Icons.power },
        { label: "Input" },
        { id: "keyboard",  label: "Keyboard",  glyph: Icons.keyboard },
        { id: "pointer",   label: "Pointer",   glyph: Icons.mouse },
        { label: "Programs" },
        { id: "fetch",     label: "Fastfetch", glyph: Icons.terminal },
        { id: "apps",      label: "Apps and Kitty", glyph: Icons.widgets },
        { id: "startup",   label: "Startup",   glyph: Icons.play },
        { id: "keybinds",  label: "Shortcuts", glyph: Icons.keyboard },
        { label: "System" },
        { id: "about",     label: "About",     glyph: Icons.help }
    ]

    ThemeState { id: themeState }
    HyprState { id: hyprState }

    readonly property var schemaPages: ({ windows: "Windows", behaviour: "Behaviour", keyboard: "Keyboard", pointer: "Pointer",
        bar: "Bar", notifications: "Notifications", power: "Power and lock", apps: "Apps and Kitty" })

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.closeRequested()

        Rectangle {
            id: sidebar
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
            width: Theme.settingsSidebar
            color: Theme.base

            ListView {
                anchors { fill: parent; margins: Theme.xs }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: Theme.xxs
                model: win.entries
                delegate: Item {
                    id: entry
                    required property var modelData
                    readonly property bool isTitle: modelData.id === undefined
                    width: ListView.view.width
                    height: isTitle ? Theme.rowLarge : Theme.row

                    Text {
                        visible: entry.isTitle
                        anchors { left: parent.left; bottom: parent.bottom; leftMargin: Theme.sm; bottomMargin: Theme.xs }
                        text: entry.modelData.label
                        color: Theme.textMuted
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.fontSmall
                        font.weight: Theme.weightSemibold
                    }
                    PanelRow {
                        visible: !entry.isTitle
                        anchors.fill: parent
                        glyph: entry.modelData.glyph ?? ""
                        label: entry.modelData.label
                        selected: win.section === entry.modelData.id
                            || (win.section === "verses" && entry.modelData.id === "widgets")
                        onClicked: win.sectionRequested(entry.modelData.id)
                    }
                }
            }
        }

        Rectangle {
            id: split
            anchors { left: sidebar.right; top: parent.top; bottom: parent.bottom }
            width: Theme.divider
            color: Theme.border
        }

        Item {   // title bar: the close button
            id: titleBar
            anchors { left: split.right; right: parent.right; top: parent.top }
            height: Theme.row + 2 * Theme.xs

            PanelRow {
                anchors { right: parent.right; top: parent.top; margins: Theme.xs }
                width: Theme.row
                height: Theme.row
                glyph: Icons.close
                onClicked: win.closeRequested()
            }
        }

        Flickable {
            id: view
            anchors { left: split.right; right: parent.right; top: titleBar.bottom; bottom: parent.bottom }
            contentHeight: body.implicitHeight + Theme.panelPadding
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: body
                x: Theme.panelPadding
                width: Math.min(view.width - 2 * Theme.panelPadding, Theme.settingsContent)
                sourceComponent: win.section === "wallpaper" ? wallpaperPage
                               : win.section === "fonts" ? fontsPage
                               : win.section === "cursor" ? cursorPage
                               : win.schemaPages[win.section] ? schemaPage
                               : win.section === "widgets" ? widgetsPage
                               : win.section === "verses" ? versePage
                               : win.section === "fetch" ? fetchPage
                               : win.section === "displays" ? displaysPage
                               : win.section === "startup" ? startupPage
                               : win.section === "keybinds" ? keybindsPage
                               : win.section === "about" ? aboutPage
                               : coloursPage
            }
        }

        Rectangle {   // scroll position, only when the page is taller than the window
            visible: view.contentHeight > view.height
            anchors.right: parent.right
            y: view.y + view.visibleArea.yPosition * view.height
            width: Theme.xxs
            height: view.visibleArea.heightRatio * view.height
            color: Theme.border
        }
    }

    onSectionChanged: view.contentY = 0

    Component { id: coloursPage;   ColoursPage { theme: themeState } }
    Component { id: wallpaperPage; WallpaperPage { theme: themeState; viewHeight: view.height - Theme.panelPadding } }
    Component { id: fontsPage;     FontsPage { theme: themeState } }
    Component { id: cursorPage;    CursorPage { theme: themeState } }
    Component {
        id: schemaPage
        SchemaPage {
            page: win.section
            title: win.schemaPages[win.section] ?? ""
            theme: themeState
            hypr: hyprState
            barConfig: win.barConfig
        }
    }
    Component {
        id: widgetsPage
        WidgetsPage { config: win.deskConfig; onVersesRequested: win.sectionRequested("verses") }
    }
    Component { id: versePage;     VersePage { onBackRequested: win.sectionRequested("widgets") } }
    Component { id: fetchPage;     FastfetchPage {} }
    Component { id: displaysPage;  MonitorsPage { hypr: hyprState } }
    Component { id: startupPage;   StartupPage { hypr: hyprState } }
    Component { id: keybindsPage;  KeybindsPage { hypr: hyprState } }
    Component { id: aboutPage;     AboutPage { theme: themeState; hypr: hyprState; barConfig: win.barConfig } }
}
