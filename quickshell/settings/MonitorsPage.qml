// Displays: resolution, refresh rate, scale and side of every screen. Reads
// Quickshell.Hyprland (no process); a change goes through hypr/scripts/settings.sh
// ("monitor set"), which keeps it in hypr/user.json and asks to keep it for 15 s.
// Only a one-shot 1.5 s timer after user.json changes, to refresh the monitor list.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property HyprState hypr

    spacing: Theme.sm

    readonly property bool locked: hypr.busy
    readonly property var scales: [1, 1.25, 1.5, 2]
    readonly property var sides: [
        { id: "left", label: "Left" }, { id: "right", label: "Right" },
        { id: "above", label: "Above" }, { id: "below", label: "Below" }
    ]

    function info(m: var): var {
        const o = m.lastIpcObject ?? {};
        const seen = {};
        const modes = [];
        for (const s of (o.availableModes ?? [])) {
            const v = String(s).replace(/Hz$/, "");
            if (!seen[v]) { seen[v] = true; modes.push(v); }
        }
        // one entry per resolution (its fastest rate), biggest first: the full list is 25+ chips
        const best = {};
        for (const v of modes) {
            const r = v.split("@")[0];
            if (!best[r] || Number(v.split("@")[1]) > Number(best[r].split("@")[1])) best[r] = v;
        }
        const cur = m.width + "x" + m.height + "@" + Number(o.refreshRate ?? 0).toFixed(2);
        const short = Object.values(best);
        if (short.length > 0 && !short.includes(cur) && modes.includes(cur)) {
            short[short.findIndex(v => v.startsWith(m.width + "x" + m.height + "@"))] = cur;
        }
        short.sort((a, b) => { const pa = a.split("@")[0].split("x"), pb = b.split("@")[0].split("x");
                               return pb[0] * pb[1] - pa[0] * pa[1]; });
        return { name: m.name, desc: o.description ?? "", w: m.width, h: m.height, x: m.x, y: m.y,
                 scale: m.scale, rate: o.refreshRate ?? 0, modes: short };
    }
    readonly property var screens: Hyprland.monitors.values.map(m => info(m))

    // size in layout pixels, which is what positions are measured in
    function lw(s: var): int { return Math.round(s.w / s.scale); }
    function lh(s: var): int { return Math.round(s.h / s.scale); }
    function modeOf(s: var): string { return s.w + "x" + s.h + "@" + Number(s.rate).toFixed(2); }

    // which side of `o` the screen `s` sits on, or "" when they do not touch
    function relation(s: var, o: var): string {
        const near = (a, b) => Math.abs(a - b) <= 1;
        if (near(s.x + lw(s), o.x)) return "left";
        if (near(s.x, o.x + lw(o))) return "right";
        if (near(s.y + lh(s), o.y)) return "above";
        if (near(s.y, o.y + lh(o))) return "below";
        return "";
    }
    // top-left of a w x h screen placed on one side of `o`, top (or left) edges aligned
    function spot(rel: string, o: var, w: int, h: int): var {
        return rel === "left" ? { x: o.x - w, y: o.y }
             : rel === "right" ? { x: o.x + lw(o), y: o.y }
             : rel === "above" ? { x: o.x, y: o.y - h }
             : { x: o.x, y: o.y + lh(o) };
    }
    function send(s: var, mode: string, x: int, y: int, scale: real): void {
        // every other screen is pinned where it is: one left on "auto" gets moved by Hyprland
        let args = ["monitor", "set", s.name, mode, String(Math.round(x)), String(Math.round(y)), String(scale)];
        for (const o of screens) {
            if (o.name !== s.name)
                args = args.concat([o.name, modeOf(o), String(o.x), String(o.y), String(o.scale)]);
        }
        hypr.run(args);
    }
    // a new mode or scale changes the size: keep the screen next to the one it touched
    function change(s: var, mode: string, scale: real): void {
        const px = mode.split("@")[0].split("x");
        const w = Math.round(Number(px[0]) / scale);
        const h = Math.round(Number(px[1]) / scale);
        let x = s.x, y = s.y;
        for (const o of screens) {
            if (o.name === s.name) continue;
            const rel = relation(s, o);
            if (rel === "") continue;
            const p = spot(rel, o, w, h);
            x = p.x;
            y = p.y;
            break;
        }
        send(s, mode, x, y, scale);
    }
    function place(s: var, o: var, rel: string): void {
        const p = spot(rel, o, lw(s), lh(s));
        send(s, modeOf(s), p.x, p.y, s.scale);
    }

    Component.onCompleted: Hyprland.refreshMonitors()
    Connections {
        target: page.hypr
        function onUserChanged(): void { settle.restart(); }
    }
    Timer { id: settle; interval: 1500; onTriggered: Hyprland.refreshMonitors() }

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
    component Label: Caption {   // a field name: brighter and larger than the notes
        Layout.topMargin: Theme.sm
        color: Theme.text
        font.pixelSize: Theme.fontSize
    }

    PanelHeader { title: "Displays" }
    HyprStatus { hypr: page.hypr }

    Rectangle {   // a change waits for an answer: a wrong mode can blank a screen
        visible: page.hypr.secondsLeft > 0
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
                text: "Keep this? Reverting in " + page.hypr.secondsLeft + " s"
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
            }
            Chip { Layout.fillWidth: false; Layout.preferredWidth: Theme.xl * 3; text: "Keep"; on: true; onClicked: page.hypr.keep() }
            Chip { Layout.fillWidth: false; Layout.preferredWidth: Theme.xl * 3; text: "Revert"; onClicked: page.hypr.revert() }
        }
    }

    Caption { text: "A new resolution, scale or side asks you to keep it. If the screen goes blank, wait: it reverts after 15 s." }

    Repeater {
        model: page.screens
        delegate: ColumnLayout {
            id: card
            required property var modelData
            readonly property var others: page.screens.filter(o => o.name !== card.modelData.name)
            readonly property string current: page.modeOf(card.modelData)
            Layout.fillWidth: true
            spacing: Theme.xs

            PanelHeader { title: card.modelData.name }
            Caption {
                text: (card.modelData.desc !== "" ? card.modelData.desc + ", " : "")
                    + card.current.replace("@", " at ") + " Hz, scale " + card.modelData.scale
            }

            Label { text: "Resolution and refresh rate" }
            Caption { visible: card.modelData.modes.length === 0; text: "This screen did not report its modes." }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.xxs
                Repeater {
                    model: card.modelData.modes
                    delegate: Chip {
                        required property string modelData
                        width: Math.max(Theme.xl * 3, label.implicitWidth + 2 * Theme.md)
                        text: modelData.replace("@", " at ")
                        on: modelData === card.current
                        onClicked: if (!page.locked && !on) page.change(card.modelData, modelData, card.modelData.scale)
                        Text { id: label; visible: false; text: parent.text; font.family: Theme.fontUi; font.pixelSize: Theme.fontSize }
                    }
                }
            }

            Label { text: "Scale" }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.xxs
                Repeater {
                    model: page.scales
                    delegate: Chip {
                        required property real modelData
                        text: String(modelData)
                        on: Math.abs(card.modelData.scale - modelData) < 0.005
                        onClicked: if (!page.locked && !on) page.change(card.modelData, card.current, modelData)
                    }
                }
            }

            Repeater {
                model: card.others
                delegate: ColumnLayout {
                    id: next
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Theme.xxs
                    Label { text: "Position, next to " + next.modelData.name }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.xxs
                        Repeater {
                            model: page.sides
                            delegate: Chip {
                                required property var modelData
                                text: modelData.label
                                on: page.relation(card.modelData, next.modelData) === modelData.id
                                onClicked: if (!page.locked && !on) page.place(card.modelData, next.modelData, modelData.id)
                            }
                        }
                    }
                }
            }

            PanelRow {
                Layout.fillWidth: true
                visible: page.hypr.user.monitors?.[card.modelData.name] !== undefined
                glyph: Icons.restart
                enabled: !page.locked
                label: "Back to automatic"
                onClicked: page.hypr.run(["monitor", "unset", card.modelData.name])
            }
        }
    }
}
