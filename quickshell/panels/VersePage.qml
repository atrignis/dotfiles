// Add and remove the lines the desk verse widget shows (desk/verses.json, which
// the widget watches). A removal can be undone while this page is open.
// No timers or processes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme

ColumnLayout {
    id: page

    signal backRequested()

    spacing: Theme.xs

    property var entries: []
    property var removed: []            // [{ at, entry }], newest last
    property bool ready: false          // false: do not overwrite the file
    property string error: ""
    readonly property bool arabic: /[\u0600-\u06FF]/.test(textInput.text)

    function save(list: var): void {
        entries = list;
        const q = v => JSON.stringify(v ?? "");
        file.setText("[\n" + list.map(e =>
            "  { \"lang\": " + q(e.lang) + ", \"text\": " + q(e.text) + ", \"by\": " + q(e.by) + " }"
        ).join(",\n") + "\n]\n");
    }
    function add(): void {
        const text = textInput.text.trim();
        if (!ready || text === "") return;
        save(entries.concat([{ lang: arabic ? "ar" : "en", text: text, by: byInput.text.trim() }]));
        textInput.text = "";
        byInput.text = "";
        Qt.callLater(list.positionViewAtEnd);
    }
    function remove(i: int): void {
        if (!ready) return;
        const next = entries.slice();
        removed = removed.concat([{ at: i, entry: next.splice(i, 1)[0] }]);
        save(next);
    }
    function undo(): void {
        if (!ready || removed.length === 0) return;
        const last = removed[removed.length - 1];
        const next = entries.slice();
        next.splice(last.at, 0, last.entry);
        removed = removed.slice(0, -1);
        save(next);
    }

    FileView {
        id: file
        path: Quickshell.shellPath("desk/verses.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const list = JSON.parse(text());
                if (!Array.isArray(list)) throw new Error("not a list");
                page.entries = list;
                page.ready = true;
                page.error = "";
            } catch (err) {
                page.ready = false;
                page.error = "Could not read verses.json, so changes are off.";
                console.warn("verses.json: " + err);
            }
        }
        onSaveFailed: err => page.error = "Saving failed (" + err + ")"
    }

    component Field: Rectangle {
        property bool active: false
        Layout.fillWidth: true
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.focusLine
        border.color: active ? Theme.accent : Theme.border
        clip: true
    }
    component Hint: Text {
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    PanelHeader { title: "Verses" }

    Hint {
        visible: page.error !== ""
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.error
        text: page.error
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.rowLarge * 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.entries
        // a new model starts at the top: stay where the user was
        property real keep: 0
        onMovementEnded: keep = contentY
        onModelChanged: Qt.callLater(() => contentY = Math.max(0, Math.min(keep, contentHeight - height)))
        delegate: RowLayout {
            id: line
            required property var modelData
            required property int index
            readonly property bool rtl: modelData.lang === "ar"
            width: ListView.view.width
            height: Theme.rowLarge
            spacing: Theme.xs
            Column {
                Layout.fillWidth: true
                Text {
                    width: parent.width
                    text: String(line.modelData.text).split("\n")[0]
                    elide: line.rtl ? Text.ElideLeft : Text.ElideRight
                    horizontalAlignment: line.rtl ? Text.AlignRight : Text.AlignLeft
                    color: Theme.text
                    font.family: line.rtl ? Theme.fontArabic : Theme.fontUi
                    font.pixelSize: Theme.fontSize
                }
                Text {
                    width: parent.width
                    text: line.modelData.by ?? ""
                    elide: Text.ElideRight
                    horizontalAlignment: line.rtl ? Text.AlignRight : Text.AlignLeft
                    color: Theme.textMuted
                    font.family: line.rtl ? Theme.fontArabic : Theme.fontUi
                    font.pixelSize: Theme.fontSmall
                }
            }
            PanelRow {
                implicitWidth: Theme.row
                glyph: Icons.close
                onClicked: {
                    list.keep = list.contentY;
                    page.remove(line.index);
                }
            }
        }
    }

    PanelRow {
        visible: page.removed.length > 0
        Layout.fillWidth: true
        glyph: Icons.restart
        label: "Undo remove"
        onClicked: page.undo()
    }

    Hint { text: "New verse (Enter starts a second line)" }
    Field {
        implicitHeight: Math.max(Theme.row * 3, textInput.implicitHeight + 2 * Theme.xs)
        active: textInput.activeFocus
        TextEdit {
            id: textInput
            anchors { fill: parent; margins: Theme.xs }
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            selectByMouse: true
            color: Theme.text
            selectionColor: Theme.selection
            font.family: page.arabic ? Theme.fontArabic : Theme.fontUi
            font.pixelSize: Theme.fontSize
        }
    }
    Field {
        implicitHeight: Theme.rowLarge
        active: byInput.activeFocus
        TextInput {
            id: byInput
            anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            selectByMouse: true
            color: Theme.text
            selectionColor: Theme.selection
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
            onAccepted: page.add()
        }
        Hint {
            anchors { fill: byInput }
            visible: byInput.text === "" && !byInput.activeFocus
            verticalAlignment: Text.AlignVCenter
            text: "Poet or source"
        }
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.add
        enabled: page.ready && textInput.text.trim() !== ""
        label: "Add"
        detail: textInput.text.trim() === "" ? "" : page.arabic ? "Arabic" : "English"
        onClicked: page.add()
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.chevronLeft
        label: "Back to widgets"
        onClicked: page.backRequested()
    }
}
