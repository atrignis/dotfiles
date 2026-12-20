// An image and nothing else. Scroll, or drag the corner that faces the middle of
// the screen, to resize. Click: next image in the folder; right click: the one
// before. File and width are kept per workspace. Decoded no larger than shown.
// No timers or processes; the folder model watches the folder while shown.
pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.folderlistmodel
import qs.theme

Item {
    id: picture

    property int tileSize: Theme.deskTile
    property url folder
    property string spot: "bottom-right"    // where DeskArea puts the widget
    property var saved: null                // { file, width }
    signal saveRequested(var state)

    property string file: saved?.file ?? ""
    property int wide: saved?.width ?? tileSize * 8
    property int index: 0

    readonly property int smallest: tileSize * 3
    readonly property int largest: tileSize * 18
    readonly property int tallest: tileSize * 15
    // height / width of the loaded image; 3:4 until there is one
    readonly property real ratio: image.status === Image.Ready && image.implicitWidth > 0
                                  ? image.implicitHeight / image.implicitWidth : 0.75

    implicitWidth: Math.round(Math.min(wide, tallest / ratio))
    implicitHeight: Math.round(implicitWidth * ratio)

    function keep(): void { saveRequested({ file: file, width: wide }) }
    function resize(width: real): void {
        wide = Math.round(Math.max(smallest, Math.min(largest, width)));
    }
    function show(i: int): void {
        if (files.count === 0) return;
        index = (i + files.count) % files.count;
        file = files.get(index, "fileName");
    }
    // the remembered file, else the first one
    function restore(): void {
        if (files.status !== FolderListModel.Ready || files.count === 0) return;
        for (let i = 0; i < files.count; i++)
            if (files.get(i, "fileName") === file) { index = i; return; }
        show(0);
    }

    FolderListModel {
        id: files
        folder: picture.folder
        showDirs: false
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif"]
        caseSensitive: false
        onStatusChanged: picture.restore()
        onCountChanged: picture.restore()
    }

    Image {
        id: image
        anchors.fill: parent
        source: files.count > 0 && picture.file !== "" ? files.folder + "/" + encodeURIComponent(picture.file) : ""
        // steps of 160 px, so dragging does not decode the file at every pixel
        sourceSize.width: Math.ceil(picture.wide / 160) * 160
        asynchronous: true
        autoTransform: true
        fillMode: Image.PreserveAspectFit
    }

    Text {   // only when there is no image to show
        visible: files.status === FolderListModel.Ready && files.count === 0
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
        text: "No images in this folder"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { picture.show(picture.index + (e.button === Qt.RightButton ? -1 : 1)); picture.keep(); }
        onWheel: e => {
            picture.resize(picture.wide + (e.angleDelta.y > 0 ? picture.tileSize : -picture.tileSize));
            picture.keep();
        }
    }

    MouseArea {   // invisible resize corner, shown by the pointer shape
        id: grip
        readonly property bool toLeft: picture.spot.endsWith("right")
        readonly property bool toTop: picture.spot.startsWith("bottom")
        x: toLeft ? 0 : parent.width - width
        y: toTop ? 0 : parent.height - height
        width: Theme.xl
        height: Theme.xl
        cursorShape: toLeft === toTop ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
        preventStealing: true

        property real startX: 0
        property int startWidth: 0
        // window coordinates: the widget moves while it grows
        onPressed: e => { startX = mapToItem(null, e.x, e.y).x; startWidth = picture.implicitWidth; }
        onPositionChanged: e => {
            const moved = mapToItem(null, e.x, e.y).x - startX;
            picture.resize(startWidth + (toLeft ? -moved : moved));
        }
        onReleased: picture.keep()
    }
}
