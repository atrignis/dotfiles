// Manual colours: pick a role, type a hex value or use the H/S/L sliders, Apply runs
// `switch.sh --set role=#hex ... --fix --live` (detached, via `apply` on the page).
// Pending edits live only in this item; the stored overrides come from
// current.json and are kept unless edited again. No timers, no processes here.
// HSL sliders are a stand-in for a wheel: no Canvas or shader, nothing painted
// continuously. Contrast floors are enforced by palette.sh (--fix nudges lightness).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme

ColumnLayout {
    id: ed

    required property var current            // parsed current.json
    signal applyRequested(var args)

    spacing: Theme.sm

    readonly property var roles: [
        { id: "accent",     label: "Accent",     base: Theme.accent },
        { id: "base",       label: "Background", base: Theme.base },
        { id: "surface",    label: "Surface",    base: Theme.surface },
        { id: "text",       label: "Text",       base: Theme.text },
        { id: "text-muted", label: "Muted text", base: Theme.textMuted },
        { id: "border",     label: "Border",     base: Theme.border }
    ]
    property string role: "accent"
    property var pending: ({})               // role -> "#rrggbb", not yet applied

    function stored(id: string): string { return (current.overrides ?? {})[id] ?? "" }
    function colorOf(id: string): color {
        if (pending[id]) return pending[id];
        if (stored(id) !== "") return stored(id);
        return roles.find(r => r.id === id).base;
    }
    function hex2(v: real): string { return Math.round(v * 255).toString(16).padStart(2, "0") }
    function hexOf(c: color): string { return "#" + hex2(c.r) + hex2(c.g) + hex2(c.b) }

    readonly property color shown: colorOf(role)
    // HSL read from the colour; a grey has hue -1, keep the last slider hue then.
    property real hue: 0
    onShownChanged: {
        if (shown.hslHue >= 0) hue = shown.hslHue;
        // leave the field alone while what is typed already means this colour
        if (parseHex(hexIn.text) !== hexOf(shown)) syncHex();
    }
    onRoleChanged: syncHex()
    Component.onCompleted: {
        if (shown.hslHue >= 0) hue = shown.hslHue;
        syncHex();
    }

    // "#rrggbb" (lower case) from six hex digits with or without "#", else "".
    function parseHex(t: string): string {
        const m = /^#?([0-9a-fA-F]{6})$/.exec(t.trim());
        return m ? "#" + m[1].toLowerCase() : "";
    }
    function syncHex(): void { hexIn.text = hexOf(shown).toUpperCase() }
    function setPending(hex: string): void {
        const p = Object.assign({}, pending);
        p[role] = hex;
        pending = p;
    }

    function edit(h: real, s: real, l: real): void {
        hue = h;
        setPending(hexOf(Qt.hsla(h, s, l, 1)));
    }

    Flow {   // role chips
        Layout.fillWidth: true
        spacing: Theme.xxs
        Repeater {
            model: ed.roles
            delegate: PanelRow {
                required property var modelData
                implicitWidth: chipText.implicitWidth + 2 * Theme.md
                label: modelData.label
                selected: ed.role === modelData.id
                detail: ed.pending[modelData.id] ? "*" : ""
                onClicked: ed.role = modelData.id
                Text { id: chipText; visible: false; text: modelData.label; font.pixelSize: Theme.fontSize; font.family: Theme.fontUi }
            }
        }
    }

    RowLayout {   // preview + hex
        Layout.fillWidth: true
        spacing: Theme.sm
        Rectangle {
            implicitWidth: Theme.rowLarge; implicitHeight: Theme.rowLarge
            radius: Theme.radius
            color: ed.shown
            border.width: Theme.divider
            border.color: Theme.border
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.rowLarge
            radius: Theme.radius
            color: Theme.base
            border.width: Theme.focusLine
            border.color: hexIn.activeFocus ? Theme.accent : Theme.border

            TextInput {   // a complete value becomes pending at once; Apply still applies
                id: hexIn
                anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                selectByMouse: true
                maximumLength: 7
                validator: RegularExpressionValidator { regularExpression: /#?[0-9a-fA-F]{0,6}/ }
                inputMethodHints: Qt.ImhNoPredictiveText
                color: Theme.text
                selectionColor: Theme.selection
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
                onTextEdited: {
                    const hex = ed.parseHex(text);
                    if (hex !== "" && hex !== ed.hexOf(ed.shown)) ed.setPending(hex);
                }
                onActiveFocusChanged: if (!activeFocus) ed.syncHex()   // drop a partial value
                onAccepted: ed.syncHex()
            }
        }
    }

    PanelSlider {
        glyph: "H"
        value: ed.hue
        onMoved: v => ed.edit(v, ed.shown.hslSaturation, ed.shown.hslLightness)
        onCommitted: v => ed.edit(v, ed.shown.hslSaturation, ed.shown.hslLightness)
    }
    PanelSlider {
        glyph: "S"
        value: ed.shown.hslSaturation
        onMoved: v => ed.edit(ed.hue, v, ed.shown.hslLightness)
        onCommitted: v => ed.edit(ed.hue, v, ed.shown.hslLightness)
    }
    PanelSlider {
        glyph: "L"
        value: ed.shown.hslLightness
        onMoved: v => ed.edit(ed.hue, ed.shown.hslSaturation, v)
        onCommitted: v => ed.edit(ed.hue, ed.shown.hslSaturation, v)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        PanelRow {
            Layout.fillWidth: true
            label: "Apply"
            enabled: Object.keys(ed.pending).length > 0
            onClicked: {
                const all = Object.assign({}, ed.current.overrides ?? {}, ed.pending);
                const args = [];
                for (const k of Object.keys(all)) args.push("--set", k + "=" + all[k]);
                if (ed.pending.accent) args.push("--accent", ed.pending.accent);   // tint neutrals to match
                args.push("--fix");
                ed.pending = ({});
                ed.applyRequested(args);
            }
        }
        PanelRow {
            Layout.fillWidth: true
            label: "Reset"
            onClicked: { ed.pending = ({}); ed.applyRequested(["--reset"]); }
        }
    }
}
