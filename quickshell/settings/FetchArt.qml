// The ASCII art: pick a file, edit it or make a new one. Saving over a file
// first copies the old text to NAME.txt.bak and needs a second click.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property FetchModel model

    Layout.fillWidth: true
    spacing: Theme.xs

    property var names: []
    property bool confirm: false        // overwrite clicked once
    property string error: ""
    readonly property string newName: nameField.text.trim().replace(/\.txt$/, "") + ".txt"
    readonly property bool nameOk: /^[A-Za-z0-9][A-Za-z0-9_.-]*\.txt$/.test(newName)
    readonly property bool exists: names.includes(newName)
    onNewNameChanged: confirm = false

    function list(): void {
        const out = [];
        for (let i = 0; i < files.count; i++) out.push(files.get(i, "fileName"));
        names = out;
    }
    function save(): void {
        if (!nameOk || editor.text.trim() === "") return;
        error = "";
        if (!exists) { write(); return; }
        if (!confirm) { confirm = true; return; }
        confirm = false;
        previous.path = "";
        previous.path = model.artDir + "/" + newName;
    }
    function write(): void {
        target.path = model.artDir + "/" + newName;
        target.setText(editor.text.replace(/\n*$/, "\n"));
    }

    FolderListModel {
        id: files
        folder: "file://" + page.model.artDir
        showDirs: false
        nameFilters: ["*.txt"]
        onCountChanged: page.list()
        onStatusChanged: page.list()
    }
    FileView {   // the art in use, loaded into the editor
        path: page.model.artDir + "/" + page.model.art
        printErrors: false
        onLoaded: {
            editor.text = text();
            nameField.text = page.model.art.replace(/\.txt$/, "");
        }
    }
    FileView {   // the file about to be replaced: copy it aside, then write
        id: previous
        printErrors: false
        onLoaded: backup.setText(text())
        onLoadFailed: err => { if (path !== "") page.error = "Could not read the old art (" + err + ")"; }
    }
    FileView {
        id: backup
        path: page.model.artDir + "/" + page.newName + ".bak"
        preload: false
        printErrors: false
        onSaved: page.write()
        onSaveFailed: err => page.error = "Backup failed, nothing changed (" + err + ")"
    }
    FileView {
        id: target
        preload: false
        printErrors: false
        onSaved: {
            // the same name must still re-render, so bypass "unchanged"
            if (page.model.art === page.newName) page.model.render();
            else page.model.set("art", page.newName);
        }
        onSaveFailed: err => page.error = "Saving the art failed (" + err + ")"
    }

    component Caption: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 4
        columnSpacing: Theme.xxs
        rowSpacing: Theme.xxs
        Repeater {
            model: page.names
            delegate: Chip {
                required property string modelData
                text: modelData.replace(/\.txt$/, "")
                on: page.model.art === modelData
                onClicked: page.model.set("art", modelData)
            }
        }
        Chip { text: "+ New"; onClicked: { nameField.text = ""; editor.text = ""; editor.forceActiveFocus(); } }
    }

    Caption { text: "Edit or paste (Ctrl+V). $2, $3, $4 switch to the other art colours; write $ as $$." }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.row * 9
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.focusLine
        border.color: editor.activeFocus ? Theme.accent : Theme.border
        clip: true

        Flickable {
            id: scroll
            anchors { fill: parent; margins: Theme.xs }
            contentWidth: Math.max(width, editor.implicitWidth)
            contentHeight: Math.max(height, editor.implicitHeight)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: editor
                width: scroll.contentWidth
                height: scroll.contentHeight
                textFormat: TextEdit.PlainText
                selectByMouse: true
                color: Theme.text
                selectionColor: Theme.selection
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSmall
                onTextChanged: page.confirm = false
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xs
        Field { id: nameField; placeholder: "Name" }
        Chip {
            Layout.fillWidth: false
            Layout.preferredWidth: Theme.xl * 6
            opacity: page.nameOk && editor.text.trim() !== "" ? 1 : 0.5
            text: page.confirm ? "Click again" : page.exists ? "Overwrite" : "Save"
            on: page.confirm
            onClicked: page.save()
        }
    }
    Caption { visible: page.error !== ""; text: page.error; color: Theme.error }
}
