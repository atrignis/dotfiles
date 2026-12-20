// Box, separator, widths, percent style and colours.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property FetchModel model

    Layout.fillWidth: true
    spacing: Theme.sm

    function opts(pairs: var): var { return pairs.map(p => ({ value: p[0], label: p[1] })) }

    // `key` in fetch.json, `fallback` = what applies while it is not set
    readonly property var controls: [
        { key: "box", fallback: "single", type: "enum", label: "Box around the rows",
          options: opts([["single", "Single"], ["rounded", "Rounded"], ["double", "Double"],
                         ["heavy", "Heavy"], ["ascii", "ASCII"], ["none", "None"]]) },
        { key: "box-width", fallback: 41, type: "int", label: "Box width", min: 10, max: 80, step: 1 },
        { key: "title", fallback: true, type: "bool", label: "Show user@host line" },
        { key: "separator", fallback: " ", type: "enum", label: "Between label and value", free: true,
          options: opts([[" ", "Space"], [": ", "Colon"], [" → ", "Arrow"], [" │ ", "Bar"], [" · ", "Dot"]]) },
        { key: "key-width", fallback: 0, type: "int", label: "Align values at column (0 = off)", min: 0, max: 30, step: 1 },
        { key: "percent", fallback: 9, type: "enum", label: "Percentages as",
          options: opts([[9, "Coloured number"], [1, "Number"], [2, "Bar"], [3, "Bar and number"], [10, "Plain bar"]]) },
        { key: "dots-symbol", fallback: "circle", type: "enum", label: "Colour dots shape",
          options: opts([["circle", "Circle"], ["square", "Square"], ["block", "Block"],
                         ["diamond", "Diamond"], ["triangle", "Triangle"], ["star", "Star"]]) },
        { key: "padding", fallback: 3, type: "int", label: "Gap between art and rows", min: 0, max: 20, step: 1 }
    ]
    readonly property var colours: [
        { id: "keys", title: "Labels" }, { id: "output", title: "Values" }, { id: "title", title: "user@host" },
        { id: "border", title: "Box" }, { id: "logo1", title: "Art colour 1" }, { id: "logo2", title: "Art colour 2 ($2)" },
        { id: "logo3", title: "Art colour 3 ($3)" }, { id: "logo4", title: "Art colour 4 ($4)" }
    ]

    Repeater {
        model: page.controls
        delegate: SettingRow {
            required property var modelData
            control: modelData
            value: page.model.cfg[modelData.key] ?? modelData.fallback
            changed: page.model.cfg[modelData.key] !== undefined
            onPicked: v => page.model.set(modelData.key, v)
            onCleared: page.model.set(modelData.key, undefined)
        }
    }

    PanelHeader { title: "Colours" }
    Repeater {
        model: page.colours
        delegate: ColourPick {
            required property var modelData
            title: modelData.title
            model: page.model
            value: page.model.cfg.colors?.[modelData.id]
            onPicked: v => page.model.setIn("colors", modelData.id, v)
        }
    }
}
