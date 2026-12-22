// Wallpaper grid (cached thumbnails; videos are marked and played by mpvpaper) and the
// cache controls: size of the cached copies, build, clean. Each button runs one
// theme/wallcache.sh command (no polling); the size is read once and after a change.
// Thumbnails load async at a small sourceSize, only for delegates the GridView creates.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property ThemeState theme
    required property real viewHeight   // visible height of the window's page area

    spacing: Theme.sm

    readonly property string script: Quickshell.env("HOME") + "/.config/theme/wallcache.sh"
    property int cacheW: 0
    property int cacheH: 0
    property bool cacheAuto: true
    property bool working: false
    property string status: ""

    function run(args: var, message: string): void {
        if (working) return;
        working = true;
        status = message;
        job.command = ["bash", script].concat(args);
        job.running = true;
    }
    function setSize(w: string, h: string): void {
        const a = parseInt(w || page.cacheW), b = parseInt(h || page.cacheH);
        if (isNaN(a) || isNaN(b)) { status = "Size must be numbers"; return; }
        run(["size", String(a), String(b)], "Size saved. Press Cache to build it.");
    }

    Process {   // size query: one short run
        id: sizeProc
        command: ["bash", page.script, "size"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const o = JSON.parse(text);
                    page.cacheW = o.width; page.cacheH = o.height; page.cacheAuto = o.auto;
                } catch (err) { console.warn("wallcache size: " + err); }
            }
        }
    }
    Process {   // size set / auto, prepare, clean
        id: job
        stderr: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const last = lines[lines.length - 1];
                if (last !== "") page.status = last;
                page.working = false;
                sizeProc.running = true;
            }
        }
    }

    ThemeHeading { id: heading; title: "Wallpaper"; theme: page.theme }

    ColumnLayout {   // cache controls
        id: tools
        Layout.fillWidth: true
        spacing: Theme.xs

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.xs
            Text {
                text: "Cache size"
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
            }
            Field { value: String(page.cacheW); placeholder: "width"; onEdited: t => page.setSize(t, "") }
            Text {
                text: "×"
                color: Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
            }
            Field { value: String(page.cacheH); placeholder: "height"; onEdited: t => page.setSize("", t) }
            Chip {
                text: "Auto"
                on: page.cacheAuto
                onClicked: page.run(["size", "auto"], "Size follows the largest connected screen. Press Cache to build it.")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.xs
            Chip {
                text: "Cache"
                onClicked: page.run(["prepare"], "Building… videos can take minutes")
            }
            Chip {
                text: "Clean cache"
                onClicked: page.run(["clean"], "Cleaning…")
            }
        }
        Text {
            Layout.fillWidth: true
            visible: page.status !== ""
            text: page.status
            wrapMode: Text.Wrap
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSmall
        }
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(cellHeight, page.viewHeight - heading.implicitHeight - tools.implicitHeight - 2 * page.spacing)
        cellWidth: Math.floor(width / 4)
        cellHeight: Math.round(cellWidth * 9 / 16) + Theme.xs
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.theme.wallpapers
        delegate: Item {
            id: cell
            required property var modelData
            readonly property bool chosen: page.theme.current.wallpaper === modelData.source
            width: grid.cellWidth
            height: grid.cellHeight
            Image {
                anchors { fill: parent; margins: Theme.xxs }
                source: "file://" + cell.modelData.thumb
                sourceSize: Qt.size(160, 90)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
            Rectangle {   // video wallpaper marker
                anchors { left: parent.left; bottom: parent.bottom; margins: Theme.xs }
                visible: !!cell.modelData.video
                width: Theme.icon; height: Theme.icon
                radius: Theme.radius
                color: Theme.base
                Text {
                    anchors.centerIn: parent
                    text: Icons.play
                    color: Theme.text
                    font.family: Theme.fontIcon
                    font.pixelSize: Theme.icon
                }
            }
            Rectangle {   // selection ring
                anchors { fill: parent; margins: Theme.xxs }
                visible: cell.chosen
                color: "transparent"
                border.width: Theme.focusLine
                border.color: Theme.accent
            }
            MouseArea { anchors.fill: parent; onClicked: page.theme.apply(["--wallpaper", cell.modelData.name, "--reset"]) }
        }
    }
}
