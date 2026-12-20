// A line of poetry or a quotation, Arabic in Nastaliq and English in a serif
// italic, the name in the same face. Click: the next one; right click: the one before. The place is kept
// per workspace. Entries are in verses.json ({ lang, text, by }), watched, so
// edits show on save. No timers or processes.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import qs.theme

Item {
    id: verse

    property int tileSize: Theme.deskTile
    property string language: "both"    // "both", "ar" or "en"
    property var saved: null            // { at }
    signal saveRequested(var state)

    property var entries: []
    property int at: saved?.at ?? 0
    readonly property var shown: entries.filter(e => language === "both" || e.lang === language)
    readonly property var entry: shown.length ? shown[at % shown.length] : null
    readonly property bool arabic: entry?.lang === "ar"

    implicitWidth: tileSize * 9
    implicitHeight: Math.max(tileSize * 2, column.implicitHeight)

    function step(by: int): void {
        if (!shown.length) return;
        at = (at % shown.length + by + shown.length) % shown.length;
        saveRequested({ at: at });
    }

    Column {
        id: column
        anchors.centerIn: parent
        width: parent.width
        spacing: Theme.sm

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: verse.entry?.text ?? "Nothing to show: check desk/verses.json"
            color: Theme.text
            font.family: verse.arabic ? Theme.fontVerseArabic : Theme.fontVerseLatin
            font.italic: !verse.arabic
            font.pixelSize: Math.round(verse.tileSize * (verse.arabic ? 0.55 : 0.65))
        }
        Rectangle {   // short rule between the lines and the name
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.xl
            height: Theme.divider
            color: Theme.accent
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: verse.entry?.by ?? ""
            color: Theme.textMuted
            font.family: verse.arabic ? Theme.fontVerseArabic : Theme.fontVerseLatin
            font.pixelSize: Math.round(verse.tileSize * 0.45)
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => verse.step(e.button === Qt.RightButton ? -1 : 1)
    }

    FileView {
        path: Qt.resolvedUrl("verses.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { verse.entries = JSON.parse(text()); }
            catch (err) { console.warn("verses.json: " + err); }
        }
    }
}
