// A page drawn from settings-schema.json. Each control's owner says where it
// goes: theme -> theme/switch.sh --token; hypr, idle -> hypr/scripts/settings.sh;
// bar -> quickshell/bar.json.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels
import qs.bar

ColumnLayout {
    id: root

    required property string page
    required property string title
    required property ThemeState theme
    required property HyprState hypr
    required property BarConfig barConfig

    spacing: Theme.sm

    // touchpad and swipe settings only where there is a touchpad
    readonly property var controls: hypr.schema.filter(c => c.page === root.page
        && (Machine.touchpad || (c.group !== "Touchpad" && c.group !== "Gestures")))
    readonly property var groups: Array.from(new Set(controls.map(c => c.group)))
    readonly property bool scripted: controls.some(c => c.owner === "hypr" || c.owner === "idle")
    readonly property bool locked: hypr.busy || theme.busy
    // switch.sh live steps a page needs; Quickshell and lock.sh follow by themselves
    readonly property string live: page === "windows" ? "hypr,mako,kitty" : page === "notifications" ? "mako" : page === "apps" ? "kitty" : ""
    readonly property bool modified: controls.some(c => chosen(c) !== undefined)
        || (page === "behaviour" && (hypr.user.float ?? []).length > 0)

    function fallback(c: var): var {
        if (c.owner !== "theme") return c.default;
        return c.key.split(".").reduce((o, k) => o?.[k], hypr.tokens);
    }
    function chosen(c: var): var {
        return c.owner === "theme" ? theme.current.tokens?.[c.key]
             : c.owner === "bar" ? barConfig.values[c.key] : hypr.user[c.key];
    }
    function set(c: var, value: var): void {
        if (c.owner === "theme") theme.apply(["--token", c.key + "=" + value], live);
        else if (c.owner === "bar") barConfig.set(c.key, value);
        else hypr.run(["set", c.key, JSON.stringify(value)]);
    }
    function clear(c: var): void {
        if (c.owner === "theme") theme.apply(["--token", c.key + "=default"], live);
        else if (c.owner === "bar") barConfig.set(c.key, undefined);
        else hypr.run(["unset", c.key]);
    }
    function reset(): void {
        const tokens = [];
        for (const c of controls)
            if (c.owner === "theme" && chosen(c) !== undefined) tokens.push("--token", c.key + "=default");
        if (tokens.length) theme.apply(tokens, live);
        if (scripted) hypr.run(["reset", page]);
        barConfig.reset(controls.filter(c => c.owner === "bar").map(c => c.key));
    }

    ThemeHeading { title: root.title; theme: root.theme }

    Text {
        Layout.fillWidth: true
        visible: root.hypr.error !== ""
        text: root.hypr.error
        wrapMode: Text.Wrap
        color: root.hypr.status.state === "error" ? Theme.error : Theme.warning
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    Rectangle {   // a risky change waits for an answer
        visible: root.hypr.secondsLeft > 0
        Layout.fillWidth: true
        implicitHeight: ask.implicitHeight + 2 * Theme.sm
        radius: Theme.radius
        color: Theme.surfaceRaised
        border.width: Theme.focusLine
        border.color: Theme.warning

        RowLayout {
            id: ask
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.sm }
            spacing: Theme.xs
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Keep this? Reverting in " + root.hypr.secondsLeft + " s"
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
            }
            Chip { Layout.fillWidth: false; Layout.preferredWidth: Theme.xl * 3; text: "Keep"; on: true; onClicked: root.hypr.keep() }
            Chip { Layout.fillWidth: false; Layout.preferredWidth: Theme.xl * 3; text: "Revert"; onClicked: root.hypr.revert() }
        }
    }

    Loader {   // rounding and window transparency, or bar position and transparency
        Layout.fillWidth: true
        active: root.page === "windows" || root.page === "bar"
        visible: active
        sourceComponent: LayoutPicker {
            part: root.page
            current: root.theme.current
            onApplyRequested: (args, live) => root.theme.apply(args, live)
        }
    }

    Repeater {
        model: root.groups
        delegate: ColumnLayout {
            id: group
            required property string modelData
            Layout.fillWidth: true
            spacing: Theme.xs

            PanelHeader { title: group.modelData }
            Repeater {
                model: root.controls.filter(c => c.group === group.modelData)
                delegate: SettingRow {
                    required property var modelData
                    control: modelData
                    value: root.chosen(modelData) ?? root.fallback(modelData)
                    changed: root.chosen(modelData) !== undefined
                    locked: root.locked
                    onPicked: v => root.set(modelData, v)
                    onCleared: root.clear(modelData)
                }
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        active: root.page === "behaviour"
        visible: active
        sourceComponent: FloatRules { hypr: root.hypr }
    }

    Loader {
        Layout.fillWidth: true
        active: root.page === "apps"
        visible: active
        sourceComponent: DefaultApps {}
    }

    Loader {
        Layout.fillWidth: true
        active: root.page === "power" || root.page === "notifications"
        visible: active
        sourceComponent: root.page === "power" ? powerExtra : notifyExtra
    }
    Component { id: powerExtra;  PowerExtra {} }
    Component { id: notifyExtra; NotifyExtra {} }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
        enabled: !root.locked && root.modified
        label: "Reset this page"
        onClicked: root.reset()
    }
    PanelRow {
        visible: root.scripted
        Layout.fillWidth: true
        glyph: Icons.restart
        enabled: !root.locked
        label: "Undo last change"
        onClicked: root.hypr.run(["undo"])
    }
}
