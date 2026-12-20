// Bar position and transparency (part "bar"), or corner rounding and window
// transparency (part "windows"). A click asks ThemeState to run theme/switch.sh,
// naming only the live steps that setting needs (Quickshell follows its rendered
// file by itself). No timers or processes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme

ColumnLayout {
    id: picker

    required property var current     // parsed current.json
    required property string part     // "bar" or "windows"
    signal applyRequested(args: var, live: string)

    spacing: Theme.xs

    component Caption: Text {
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    component Choices: RowLayout {
        id: choices
        required property var options      // [{ value, label }]
        required property var chosen
        signal picked(value: var)
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: choices.options
            delegate: Chip {
                required property var modelData
                text: modelData.label
                on: choices.chosen === modelData.value
                onClicked: choices.picked(modelData.value)
            }
        }
    }

    function percents(values: var): var {
        // shown as transparency: 100 % opaque reads "Off"
        return values.map(v => ({ value: v, label: v === 100 ? "Off" : (100 - v) + " %" }));
    }

    Caption { visible: picker.part === "bar"; text: "Bar position" }
    Choices {
        visible: picker.part === "bar"
        options: [{ value: "left", label: "Left" }, { value: "right", label: "Right" },
                  { value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }]
        chosen: Theme.barPosition
        onPicked: value => picker.applyRequested(["--bar-position", value], "")
    }

    Caption { visible: picker.part === "windows"; text: "Corner rounding (px)" }
    Choices {
        visible: picker.part === "windows"
        options: [0, 4, 8, 12, 16].map(v => ({ value: v, label: String(v) }))
        chosen: Theme.radius
        onPicked: value => picker.applyRequested(["--radius", String(value)], "hypr,mako")
    }

    Caption { visible: picker.part === "windows"; text: "Window transparency" }
    Choices {
        visible: picker.part === "windows"
        options: picker.percents([100, 95, 90, 85, 80])
        chosen: picker.current["window-opacity"] ?? 100
        onPicked: value => picker.applyRequested(["--window-opacity", String(value)], "hypr")
    }

    Caption { visible: picker.part === "bar"; text: "Bar transparency" }
    Choices {
        visible: picker.part === "bar"
        options: picker.percents([100, 90, 75, 60, 40])
        chosen: Math.round(Theme.opacityBar * 100)
        onPicked: value => picker.applyRequested(["--bar-opacity", String(value)], "")
    }
}
