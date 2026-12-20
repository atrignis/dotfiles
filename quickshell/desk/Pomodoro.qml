// Pomodoro timer. The countdown lives in DeskStore, so it keeps running when a
// window hides the widget. This redraws once a second only while the widget is
// shown and the timer runs.
pragma ComponentBehavior: Bound
import QtQuick
import qs.theme

Column {
    id: pomodoro

    required property DeskStore store
    property double now: Date.now()
    property int tileSize: Theme.deskTile

    readonly property int seconds: Math.ceil(store.remaining(now) / 1000)
    function two(n: int): string { return (n < 10 ? "0" : "") + n }

    spacing: Theme.sm

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: pomodoro.store.running
        onTriggered: pomodoro.now = Date.now()
    }

    DeskHeader { title: "Timer"; detail: pomodoro.store.error }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.xs
        DeskButton {
            text: "Focus"
            on: pomodoro.store.phase === "focus"
            onClicked: pomodoro.store.setPhase("focus")
        }
        DeskButton {
            text: "Break"
            on: pomodoro.store.phase === "break"
            onClicked: pomodoro.store.setPhase("break")
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.sm
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "−"
            opacity: pomodoro.store.running ? 0 : 1
            enabled: !pomodoro.store.running
            onClicked: pomodoro.store.adjust(-1)
        }
        Text {
            text: pomodoro.two(Math.floor(pomodoro.seconds / 60)) + ":" + pomodoro.two(pomodoro.seconds % 60)
            color: Theme.accent
            font.family: Theme.fontClock
            font.pixelSize: Math.round(Theme.fontDisplay * pomodoro.tileSize / Theme.deskTile)
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "+"
            opacity: pomodoro.store.running ? 0 : 1
            enabled: !pomodoro.store.running
            onClicked: pomodoro.store.adjust(1)
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.xs
        DeskButton {
            text: pomodoro.store.running ? "Pause" : "Start"
            onClicked: {
                pomodoro.now = Date.now();
                if (pomodoro.store.running) pomodoro.store.pause();
                else pomodoro.store.start();
            }
        }
        DeskButton { text: "Reset"; onClicked: pomodoro.store.reset() }
    }
}
