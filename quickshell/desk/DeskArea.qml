// All widgets of one screen, arranged so they never cover each other. Each one
// goes as close as it can to its chosen spot; if they cannot all fit, all shrink
// a step. Recomputed only when a widget, its size or a setting changes.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Item {
    id: area

    required property DeskConfig config
    property var items: []          // "workspace/kind"
    property var rects: []          // [{ x, y, width, height, scale }] in items order

    // Where a widget of size w x h wants to be for a named spot.
    function wanted(spot: string, w: real, h: real): var {
        return {
            x: spot.endsWith("left") ? 0 : spot.endsWith("right") ? width - w : (width - w) / 2,
            y: spot.startsWith("top") ? 0 : spot.startsWith("bottom") ? height - h : (height - h) / 2
        };
    }

    // boxes: [{ w, h, spot }], placed in `order`. null if one does not fit.
    function pack(boxes: var, order: var, scale: real): var {
        const gap = Theme.gapsOut;
        const stacked = config.stack === "column";
        const placed = [], out = new Array(boxes.length);
        for (const i of order) {
            const w = Math.ceil(boxes[i].w * scale), h = Math.ceil(boxes[i].h * scale);
            const want = wanted(boxes[i].spot, w, h);
            // only positions that touch the wanted one, an edge or a neighbour matter
            const xs = [want.x, 0, width - w], ys = [want.y, 0, height - h];
            for (const p of placed) {
                xs.push(p.x + p.width + gap, p.x - gap - w, p.x, p.x + p.width - w);
                ys.push(p.y + p.height + gap, p.y - gap - h, p.y, p.y + p.height - h);
            }
            let best = null, cost = Infinity;
            for (const x of xs) {
                if (x < 0 || x + w > width) continue;
                for (const y of ys) {
                    if (y < 0 || y + h > height) continue;
                    // "side by side" makes leaving the row expensive, "stacked" the column
                    const c = (x - want.x) * (x - want.x) * (stacked ? 4 : 1)
                            + (y - want.y) * (y - want.y) * (stacked ? 1 : 4);
                    if (c >= cost) continue;
                    if (placed.some(p => x < p.x + p.width + gap && p.x < x + w + gap
                                      && y < p.y + p.height + gap && p.y < y + h + gap)) continue;
                    best = { x: Math.round(x), y: Math.round(y), width: w, height: h, scale: scale };
                    cost = c;
                }
            }
            if (!best) return null;
            placed.push(best);
            out[i] = best;
        }
        return out;
    }

    function arrange(boxes: var): var {
        const listed = boxes.map((b, i) => i);
        // towards a right or bottom edge the last of the list takes the edge
        listed.sort((a, b) => {
            const back = s => s.endsWith("right") || s.startsWith("bottom");
            return boxes[a].spot === boxes[b].spot && back(boxes[a].spot) ? b - a : a - b;
        });
        const bySize = listed.slice().sort((a, b) => boxes[b].w * boxes[b].h - boxes[a].w * boxes[a].h);
        // how far, in total, a result leaves widgets from where they were wanted
        const moved = out => out.reduce((sum, r, i) => {
            const want = wanted(boxes[i].spot, r.width, r.height);
            return sum + Math.hypot(r.x - want.x, r.y - want.y);
        }, 0);
        for (const scale of [1, 0.9, 0.8, 0.7, 0.6]) {
            // two placing orders (as listed, big ones first): keep the calmer result
            const tries = [pack(boxes, listed, scale), pack(boxes, bySize, scale)].filter(o => o !== null);
            if (tries.length) return tries.reduce((a, b) => moved(b) < moved(a) ? b : a);
        }
        // hopeless (tiny screen): overlap at the wanted spots
        return boxes.map(b => Object.assign(wanted(b.spot, b.w * 0.6, b.h * 0.6),
                                            { width: b.w * 0.6, height: b.h * 0.6, scale: 0.6 }));
    }

    function relayout(): void {
        if (width <= 0 || height <= 0) return;
        const boxes = [];
        for (let i = 0; i < frames.count; i++) {
            const f = frames.itemAt(i);
            if (!f) return;
            boxes.push({ w: f.implicitWidth, h: f.implicitHeight,
                         spot: config.positionFor(f.wsName, f.kind) });
        }
        rects = arrange(boxes);
    }
    function later(): void { Qt.callLater(relayout) }   // once per burst of changes

    onWidthChanged: later()
    onHeightChanged: later()

    Connections {
        target: area.config
        function onPlacedChanged(): void { area.later() }
        function onStackChanged(): void { area.later() }
        function onCornerChanged(): void { area.later() }
    }

    Repeater {
        id: frames
        model: area.items
        onItemAdded: area.later()
        onItemRemoved: area.later()
        delegate: DeskFrame {
            required property string modelData
            required property int index
            readonly property var rect: area.rects[index] ?? null

            config: area.config
            wsName: modelData.slice(0, modelData.lastIndexOf("/"))
            kind: modelData.slice(modelData.lastIndexOf("/") + 1)

            visible: rect !== null
            x: rect?.x ?? 0
            y: rect?.y ?? 0
            width: implicitWidth
            height: implicitHeight
            scale: rect?.scale ?? 1
            transformOrigin: Item.TopLeft
            onImplicitWidthChanged: area.later()
            onImplicitHeightChanged: area.later()
        }
    }
}
