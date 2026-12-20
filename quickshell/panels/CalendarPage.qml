// Calendar: month grid with today marked, previous/next month, back to today.
// The week starts on the locale's first day. Only SystemClock (minute precision)
// updates it: no timers, no processes.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.theme

ColumnLayout {
    id: page

    spacing: Theme.sm

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property date today: clock.date
    property int offset: 0      // months from the current one
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7   // Qt: 1 Mon .. 7 Sun -> JS 0 Sun .. 6 Sat

    // 42 cells (6 weeks) starting at the week that contains the 1st
    readonly property var days: {
        const lead = (shown.getDay() - firstDay + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(shown.getFullYear(), shown.getMonth(), 1 - lead + i));
        return out;
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    // ---- big time and full date ----
    Item {   // seven-segment clock; dim "88:88" behind draws the unlit segments
        implicitWidth: bigGhost.implicitWidth
        implicitHeight: bigGhost.implicitHeight
        Text {
            id: bigGhost
            text: "88:88"
            color: Theme.textMuted
            opacity: Theme.fontClock.startsWith("DSEG") ? 0.1 : 0   // ghost segments
            font.family: Theme.fontClock
            font.pixelSize: Theme.fontDisplay
        }
        Text {
            text: Qt.formatDateTime(page.today, "hh:mm")
            color: Theme.text
            font.family: Theme.fontClock
            font.pixelSize: Theme.fontDisplay
        }
    }
    Text {
        text: Qt.formatDateTime(page.today, "dddd d MMMM yyyy")
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSize
    }

    // ---- month header ----
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs

        PanelRow {
            implicitWidth: Theme.barCell
            glyph: Icons.chevronLeft
            onClicked: page.offset -= 1
        }
        PanelRow {
            Layout.fillWidth: true
            label: Qt.formatDateTime(page.shown, "MMMM yyyy")
            detail: page.offset !== 0 ? "Today" : ""
            onClicked: page.offset = 0
        }
        PanelRow {
            implicitWidth: Theme.barCell
            glyph: Icons.chevronRight
            onClicked: page.offset += 1
        }
    }

    // ---- weekday names + day grid ----
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        rowSpacing: Theme.xxs
        columnSpacing: Theme.xxs

        Repeater {
            model: 7
            Text {
                required property int index
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((page.firstDay + index) % 7, Locale.ShortFormat)
                color: Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSmall
                font.weight: Theme.weightMedium
            }
        }

        Repeater {
            model: page.days
            delegate: Rectangle {
                id: cell
                required property date modelData
                readonly property bool isToday: page.sameDay(modelData, page.today)
                readonly property bool inMonth: modelData.getMonth() === page.shown.getMonth()

                Layout.fillWidth: true
                implicitHeight: Theme.row
                radius: Theme.radius
                color: cell.isToday ? Theme.accent : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: cell.modelData.getDate()
                    color: cell.isToday ? Theme.textOnAccent
                         : cell.inMonth ? Theme.text : Theme.textMuted
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.fontSize
                    font.weight: cell.isToday ? Theme.weightSemibold : Theme.weightRegular
                }
            }
        }
    }
}
