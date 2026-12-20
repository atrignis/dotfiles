// Fastfetch editor: live preview (real values, art drawn beside them), then
// rows, style and art.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    spacing: Theme.sm

    property string tab: "rows"

    FetchModel { id: fetch }
    FileView {
        id: art
        path: fetch.artDir + "/" + fetch.art
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    PanelHeader { title: "Fastfetch" }

    Text {
        Layout.fillWidth: true
        visible: fetch.error !== ""
        text: fetch.error
        wrapMode: Text.Wrap
        color: Theme.error
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    Rectangle {   // preview
        Layout.fillWidth: true
        implicitHeight: Math.max(drawing.implicitHeight, info.implicitHeight) + 2 * Theme.sm
        radius: Theme.radius
        color: Theme.base
        border.width: Theme.divider
        border.color: Theme.border

        Flickable {
            anchors { fill: parent; margins: Theme.sm }
            contentWidth: both.implicitWidth
            contentHeight: height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: both
                spacing: Theme.lg
                Text {
                    id: drawing
                    textFormat: Text.StyledText
                    text: fetch.artHtml(art.text())
                    color: Theme.accent
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSmall
                }
                Text {
                    id: info
                    textFormat: Text.StyledText
                    text: fetch.output
                    color: Theme.text
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSmall
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs
        Chip { text: "Rows"; on: page.tab === "rows"; onClicked: page.tab = "rows" }
        Chip { text: "Style"; on: page.tab === "style"; onClicked: page.tab = "style" }
        Chip { text: "Art"; on: page.tab === "art"; onClicked: page.tab = "art" }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: page.tab === "style" ? styleTab : page.tab === "art" ? artTab : rowsTab
    }
    Component { id: rowsTab;  FetchRows  { model: fetch } }
    Component { id: styleTab; FetchStyle { model: fetch } }
    Component { id: artTab;   FetchArt   { model: fetch } }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
        label: "Undo"
        enabled: fetch.history.length > 0
        onClicked: fetch.undo()
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.restart
        label: "Reset rows and style (keeps the art)"
        enabled: Object.keys(fetch.cfg).some(k => k !== "art")
        onClicked: fetch.change(c => { for (const k of Object.keys(c)) if (k !== "art") delete c[k]; })
    }
    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.play
        label: "Try it in a terminal"
        onClicked: Quickshell.execDetached(["kitty", "--hold", "fastfetch"])
    }
}
