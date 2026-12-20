// Screen brightness, from SysStats. Set on release or wheel only (one
// brightnessctl run). Exists only while the panel shows it; no timers.
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.bar

ColumnLayout {
    id: page

    required property SysStats stats

    spacing: Theme.sm

    PanelHeader { title: "Brightness" }

    PanelSlider {
        value: page.stats.brightness
        glyph: Icons.brightness
        // linear percent so the value read back matches the slider; 0 allowed
        onCommitted: v => page.stats.setBrightness(Math.round(v * 100) + "%")
    }
}
