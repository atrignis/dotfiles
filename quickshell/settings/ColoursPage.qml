// Variant, accent preset or wallpaper hue, and custom colours per role.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property ThemeState theme

    spacing: Theme.sm

    readonly property var variants: [
        { id: "dark", label: "Dark" }, { id: "light", label: "Light" }, { id: "black", label: "Black" }
    ]

    ThemeHeading { title: "Colours"; theme: page.theme }

    RowLayout {   // variant
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: page.variants
            delegate: Chip {
                required property var modelData
                text: modelData.label
                on: page.theme.current.variant === modelData.id
                onClicked: page.theme.apply(["--variant", modelData.id])
            }
        }
    }

    RowLayout {   // accent presets
        Layout.fillWidth: true
        spacing: Theme.sm
        Repeater {
            model: page.theme.accents
            delegate: Item {
                id: sw
                required property var modelData
                readonly property bool chosen: page.theme.current.accent === modelData.name
                Layout.fillWidth: true
                implicitHeight: Theme.rowLarge
                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.rowLarge; height: Theme.rowLarge
                    radius: Theme.radius
                    color: page.theme.swatch(sw.modelData.hue)
                    border.width: sw.chosen ? Theme.focusLine : Theme.divider
                    border.color: sw.chosen ? Theme.text : Theme.border
                }
                MouseArea { anchors.fill: parent; onClicked: page.theme.apply(["--accent", sw.modelData.name, "--reset"]) }
            }
        }
    }

    PanelRow {   // accent from the wallpaper's dominant hue
        Layout.fillWidth: true
        glyph: Icons.image
        label: "Follow wallpaper hue"
        enabled: page.theme.wallpaperHue !== null
        selected: page.theme.followsWallpaper
        detail: page.theme.wallpaperHue === null ? "no hue" : ""
        glyphColor: page.theme.wallpaperHue === null ? Theme.textMuted : page.theme.swatch(page.theme.wallpaperHue)
        onClicked: page.theme.apply(["--accent", "wallpaper", "--reset"])
    }

    PanelHeader { title: "Custom colours" }

    ColorEditor {
        Layout.fillWidth: true
        current: page.theme.current
        onApplyRequested: args => page.theme.apply(args)
    }
}
