// One desk widget: bordered box, the widget, and a close button shown on hover.
// The picture is bare: the border alone, no padding and no button.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Rectangle {
    id: frame

    required property DeskConfig config
    required property string wsName
    required property string kind

    readonly property bool bare: kind === "picture"
    readonly property int pad: bare ? Theme.barEdge : Theme.md

    implicitWidth: content.implicitWidth + 2 * pad
    implicitHeight: content.implicitHeight + 2 * pad
    radius: Theme.radius
    color: Theme.base
    border.width: Theme.barEdge
    border.color: Theme.border

    HoverHandler { id: hover }

    Loader {
        id: content
        anchors.centerIn: parent
        focus: true
        sourceComponent: ({ "note": noteComp, "todo": todoComp, "timer": timerComp, "keys": keysComp,
                            "2048": gameComp, "mines": minesComp, "sudoku": sudokuComp,
                            "fifteen": fifteenComp, "lights": lightsComp, "picture": pictureComp,
                            "verse": verseComp })[frame.kind] ?? clockComp
    }

    DeskHelp {   // games only: their header's help button
        visible: content.item?.helpOpen === true
        anchors.fill: parent
        anchors.margins: Theme.md
        anchors.topMargin: Theme.md + Theme.icon + 2 * Theme.xs + Theme.xs
        text: visible ? content.item.help : ""
        onClosed: content.item.helpOpen = false
    }

    Rectangle {   // close: hide on this workspace
        // clock: bottom right (beside the date); others: their header row (top)
        visible: hover.hovered && !frame.bare
        x: parent.width - width - Theme.xs
        y: frame.kind === "clock" ? parent.height - height - Theme.xs : Theme.xs
        implicitWidth: Theme.icon + 2 * Theme.xs
        implicitHeight: implicitWidth
        radius: Theme.radius
        color: closeArea.containsMouse ? Theme.surfaceRaised : Theme.base

        Text {
            anchors.centerIn: parent
            text: Icons.close
            color: closeArea.containsMouse ? Theme.error : Theme.textMuted
            font.family: Theme.fontIcon
            font.pixelSize: Theme.icon
        }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: frame.config.close(frame.wsName, frame.kind)
        }
    }

    Component { id: noteComp; StickyNote { tileSize: frame.config.tileFor(frame.kind); store: frame.config.store; wsName: frame.wsName } }
    Component { id: todoComp; TodoList { tileSize: frame.config.tileFor(frame.kind); store: frame.config.store } }
    Component { id: timerComp; Pomodoro { tileSize: frame.config.tileFor(frame.kind); store: frame.config.store } }
    Component { id: keysComp; KeySheet {tileSize: frame.config.tileFor(frame.kind)} }
    Component {
        id: clockComp
        TtyClock {
            block: frame.config.clockBlock
            showDate: frame.config.clockDate
        }
    }
    Component {
        id: pictureComp
        Picture {
            tileSize: frame.config.tileFor(frame.kind)
            folder: "file://" + frame.config.pictureFolders[frame.config.pictures]
            spot: frame.config.positionFor(frame.wsName, frame.kind)
            saved: frame.config.store.game(frame.wsName, "picture")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "picture", state)
        }
    }
    Component {
        id: verseComp
        Verse {
            tileSize: frame.config.tileFor(frame.kind)
            language: frame.config.verses
            saved: frame.config.store.game(frame.wsName, "verse")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "verse", state)
        }
    }
    Component {
        id: gameComp
        Game2048 {
            tileSize: frame.config.tileFor(frame.kind)
            saved: frame.config.store.game(frame.wsName, "2048")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "2048", state)
        }
    }
    Component {
        id: minesComp
        Minesweeper {
            tileSize: frame.config.tileFor(frame.kind)
            saved: frame.config.store.game(frame.wsName, "mines")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "mines", state)
        }
    }
    Component {
        id: sudokuComp
        Sudoku {
            tileSize: frame.config.tileFor(frame.kind)
            saved: frame.config.store.game(frame.wsName, "sudoku")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "sudoku", state)
        }
    }
    Component {
        id: fifteenComp
        Fifteen {
            tileSize: frame.config.tileFor(frame.kind)
            saved: frame.config.store.game(frame.wsName, "fifteen")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "fifteen", state)
        }
    }
    Component {
        id: lightsComp
        LightsOut {
            tileSize: frame.config.tileFor(frame.kind)
            saved: frame.config.store.game(frame.wsName, "lights")
            onSaveRequested: state => frame.config.store.setGame(frame.wsName, "lights", state)
        }
    }
}
