// Desk widget settings: pick a workspace, then drag widgets around a small
// picture of the screen (or click a widget, then a spot). Writes through the
// shared DeskConfig (desk.json). Exists only while the tab is open; no timers,
// no processes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.theme
import qs.desk

ColumnLayout {
    id: page

    required property DeskConfig config
    signal versesRequested()

    spacing: Theme.sm

    // "" = default, else a workspace name. Starts on the focused workspace.
    property string scopeName: ""
    Component.onCompleted: scopeName = Hyprland.focusedWorkspace?.name ?? ""
    onScopeNameChanged: picked = ""

    property string picked: ""     // widget selected by a click, waiting for a spot
    property bool appearance: false

    readonly property var scopes: {
        const names = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"];
        const extra = Object.keys(config.perWorkspace).concat(scopeName ? [scopeName] : []);
        for (const n of extra)
            if (!names.includes(n)) names.push(n);
        return names;
    }
    readonly property var chosen: config.listFor(scopeName)

    function hasOwn(name: string): bool {
        return name !== "" && (config.perWorkspace[name] !== undefined || config.placed[name] !== undefined);
    }
    function label(id: string): string {
        return config.kinds.find(k => k.id === id)?.label ?? id;
    }
    function shortLabel(id: string): string {
        return config.kinds.find(k => k.id === id)?.short ?? id;
    }
    function toggle(id: string): void {
        picked = "";
        if (chosen.includes(id)) {
            config.setList(scopeName, chosen.filter(k => k !== id));
            return;
        }
        // a new widget goes to a free spot instead of piling onto a taken one
        const taken = chosen.map(k => config.positionFor(scopeName, k));
        const wanted = config.positionFor(scopeName, id);
        const free = ["bottom-right", "top-right", "top-left", "bottom-left", "right", "left",
                      "top", "bottom", "center"].find(s => !taken.includes(s));
        if (taken.includes(wanted) && free) config.setPosition(scopeName, id, free);
        config.setList(scopeName, chosen.concat([id]));
    }
    // Put a widget on a spot. `first`: ahead of the widgets already there.
    function move(id: string, spot: string, first: bool): void {
        picked = "";
        const list = chosen.slice();
        const others = list.filter(k => k !== id);
        const shared = others.some(k => config.positionFor(scopeName, k) === spot);
        config.setPosition(scopeName, id, spot);
        const order = first ? [id].concat(others) : others.concat([id]);
        if (shared && order.join() !== list.join()) config.setList(scopeName, order);
    }

    component Label: Text {
        property bool heading: false   // section title
        color: heading ? Theme.text : Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: heading ? Theme.fontSize : Theme.fontSmall
        font.weight: heading ? Theme.weightSemibold : Theme.weightRegular
    }

    // A labelled line of exclusive choices.
    component Choice: RowLayout {
        id: choice
        property string title
        property string key          // DeskConfig property
        property var values
        property var labels
        Layout.fillWidth: true
        spacing: Theme.xxs
        Label { text: choice.title; Layout.preferredWidth: Theme.xl * 2 }
        Repeater {
            model: choice.values
            delegate: Chip {
                required property var modelData
                required property int index
                text: choice.labels[index]
                on: page.config[choice.key] === modelData
                onClicked: page.config.set(choice.key, modelData)
            }
        }
    }

    PanelHeader {
        title: "Widgets"
        hasSwitch: true
        checked: page.config.enabled
        onToggled: page.config.set("enabled", !page.config.enabled)
    }

    Label {
        visible: page.config.broken
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.error
        text: "Could not read desk.json, so changes are off. See `qs log`."
    }

    RowLayout {
        Layout.fillWidth: true
        Label { heading: true; text: "Workspace"; Layout.fillWidth: true }
        Chip {
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.xl * 3
            text: "Default"
            on: page.scopeName === ""
            onClicked: page.scopeName = ""
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 10
        columnSpacing: Theme.xxs
        rowSpacing: Theme.xxs
        Repeater {
            model: page.scopes
            delegate: Chip {
                required property string modelData
                text: modelData
                on: page.scopeName === modelData
                dot: page.config.listFor(modelData).length > 0
                onClicked: page.scopeName = modelData
            }
        }
    }

    Label {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        text: page.picked !== "" ? "Now click where " + page.label(page.picked) + " should go."
            : page.chosen.length === 0 ? "No widgets here. Turn one on below."
            : "Drag a widget to a spot. Crowded ones move aside."
    }

    // The screen (flattened), as 3 x 3 spots. Widgets on one spot are laid out like on the desktop.
    Rectangle {
        id: map
        Layout.fillWidth: true
        implicitHeight: Math.round(width * 0.42)   // wider than the screen, to stay short
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.barEdge
        border.color: Theme.borderActive
        opacity: page.config.enabled ? 1 : 0.5

        readonly property real cellWidth: width / 3
        readonly property real cellHeight: height / 3
        property string dragId: ""
        property point dragAt: Qt.point(0, 0)
        readonly property int hoverCell: dragId === "" ? -1 : cellAt(dragAt)

        function cellAt(p: point): int {
            if (p.x < 0 || p.y < 0 || p.x >= width || p.y >= height) return -1;
            return Math.floor(p.y / cellHeight) * 3 + Math.floor(p.x / cellWidth);
        }
        function drop(id: string, p: point): void {
            const cell = cellAt(p);
            if (cell < 0) return;
            const first = page.config.stack === "column" ? p.y % cellHeight < cellHeight / 2
                                                         : p.x % cellWidth < cellWidth / 2;
            page.move(id, page.config.positions[cell], first);
        }

        Repeater {
            model: page.config.positions
            delegate: Item {
                id: spot
                required property string modelData
                required property int index
                x: (index % 3) * map.cellWidth
                y: Math.floor(index / 3) * map.cellHeight
                width: map.cellWidth
                height: map.cellHeight

                readonly property var here: page.chosen.filter(id =>
                    page.config.positionFor(page.scopeName, id) === modelData)

                Rectangle {   // drop target
                    anchors { fill: parent; margins: Theme.xxs }
                    radius: Theme.radius
                    color: map.hoverCell === spot.index || (page.picked !== "" && spotArea.containsMouse)
                           ? Theme.selection : "transparent"
                    border.width: Theme.divider
                    border.color: Theme.border
                }
                MouseArea {
                    id: spotArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: e => {
                        if (page.picked !== "")
                            map.drop(page.picked, mapToItem(map, e.x, e.y));
                    }
                }

                Grid {
                    // pushed towards the same screen edges as the real widget
                    x: spot.index % 3 === 0 ? Theme.xs
                     : spot.index % 3 === 2 ? parent.width - width - Theme.xs : (parent.width - width) / 2
                    y: spot.index < 3 ? Theme.xs
                     : spot.index > 5 ? parent.height - height - Theme.xs : (parent.height - height) / 2
                    columns: spot.here.length > 2 ? 2
                           : page.config.stack === "column" ? 1 : Math.max(1, spot.here.length)
                    spacing: Theme.xxs

                    Repeater {
                        model: spot.here
                        delegate: Rectangle {
                            id: tile
                            required property string modelData
                            implicitWidth: Theme.xl * 2 - Theme.xs
                            implicitHeight: Theme.lg
                            radius: Theme.radius
                            color: page.picked === modelData ? Theme.textOnAccent : Theme.accent
                            border.width: Theme.focusLine
                            border.color: Theme.accent
                            opacity: map.dragId === modelData ? 0.4 : 1

                            Text {
                                anchors.centerIn: parent
                                text: page.shortLabel(tile.modelData)
                                color: page.picked === tile.modelData ? Theme.accent : Theme.textOnAccent
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.fontSmall
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: map.dragId === "" ? Qt.OpenHandCursor : Qt.ClosedHandCursor
                                preventStealing: true
                                property point start
                                onPressed: e => start = Qt.point(e.x, e.y)
                                onPositionChanged: e => {
                                    if (Math.abs(e.x - start.x) + Math.abs(e.y - start.y) < Theme.sm
                                        && map.dragId === "") return;
                                    map.dragAt = mapToItem(map, e.x, e.y);
                                    map.dragId = tile.modelData;
                                }
                                onReleased: e => {
                                    const id = map.dragId;
                                    map.dragId = "";
                                    if (id !== "") map.drop(id, mapToItem(map, e.x, e.y));
                                    else page.picked = page.picked === tile.modelData ? "" : tile.modelData;
                                }
                                onCanceled: map.dragId = ""
                            }
                        }
                    }
                }
            }
        }

        Rectangle {   // follows the pointer while dragging
            visible: map.dragId !== ""
            x: map.dragAt.x - width / 2
            y: map.dragAt.y - height / 2
            width: Theme.xl * 2 - Theme.xs
            height: Theme.lg + Theme.xs
            radius: Theme.radius
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: page.shortLabel(map.dragId)
                color: Theme.textOnAccent
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSmall
            }
        }
    }

    Repeater {   // which widgets and games this workspace has
        model: [false, true]
        delegate: ColumnLayout {
            id: group
            required property bool modelData
            visible: !page.appearance   // make room for the size section
            Layout.fillWidth: true
            spacing: Theme.xxs

            Label { text: group.modelData ? "Games" : "Widgets" }
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: Theme.xxs
                rowSpacing: Theme.xxs
                Repeater {
                    model: page.config.kinds.filter(k => k.game === group.modelData)
                    delegate: Chip {
                        required property var modelData
                        on: page.chosen.includes(modelData.id)
                        glyph: on ? Icons.check : ""
                        text: modelData.label
                        onClicked: page.toggle(modelData.id)
                    }
                }
            }
        }
    }

    Choice {
        visible: !page.appearance && page.chosen.includes("picture")
        title: "Picture"
        key: "pictures"
        values: ["pictures", "screenshots", "wallpapers"]
        labels: ["Pictures", "Screenshots", "Wallpapers"]
    }
    Choice {
        visible: !page.appearance && page.chosen.includes("verse")
        title: "Quote"
        key: "verses"
        values: ["both", "ar", "en"]
        labels: ["Both", "Arabic", "English"]
    }

    PanelRow {
        visible: !page.appearance
        Layout.fillWidth: true
        glyph: Icons.add
        label: "Add or remove quotes"
        onClicked: page.versesRequested()
    }

    PanelRow {
        visible: page.hasOwn(page.scopeName)
        Layout.fillWidth: true
        glyph: Icons.restart
        label: "Reset workspace " + page.scopeName + " to default"
        onClicked: { page.picked = ""; page.config.useDefault(page.scopeName); }
    }

    PanelRow {
        visible: Object.keys(page.config.closed).length > 0
        Layout.fillWidth: true
        glyph: Icons.restart
        label: "Reopen closed widgets"
        onClicked: page.config.reopen()
    }

    PanelRow {
        Layout.fillWidth: true
        glyph: page.appearance ? Icons.chevronDown : Icons.chevronRight
        label: "Size and layout"
        detail: "all workspaces"
        onClicked: page.appearance = !page.appearance
    }

    ColumnLayout {
        visible: page.appearance
        Layout.fillWidth: true
        spacing: Theme.xs

        Label { heading: true; text: "Size" }
        GridLayout {   // one line per widget; muted names are off on this workspace
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Theme.sm
            rowSpacing: Theme.xxs
            Repeater {
                model: page.config.kinds.filter(k => k.sized !== false)
                delegate: RowLayout {
                    id: sizing
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.xxs
                    Label {
                        Layout.preferredWidth: Theme.xl * 2
                        text: sizing.modelData.short
                        color: page.chosen.includes(sizing.modelData.id) ? Theme.text : Theme.textMuted
                    }
                    Repeater {
                        model: page.config.sizes
                        delegate: Chip {
                            required property string modelData
                            text: modelData.charAt(0).toUpperCase()
                            on: page.config.sizeFor(sizing.modelData.id) === modelData
                            onClicked: page.config.setSize(sizing.modelData.id, modelData)
                        }
                    }
                }
            }
        }

        Label { heading: true; text: "Layout" }
        Choice {
            title: "Together"
            key: "stack"
            values: ["row", "column"]
            labels: ["Side by side", "Stacked"]
        }
        Choice {
            title: "Date"
            key: "clockDate"
            values: [true, false]
            labels: ["Shown", "Hidden"]
        }
    }
}
