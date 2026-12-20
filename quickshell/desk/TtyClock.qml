// tty-clock look: HH:MM drawn as 3x5 blocks in `accent` (tty-clock's number
// matrix, one block = one square of `block` px), date below (tty-clock's
// default %F format). SystemClock at minute precision: one redraw per minute,
// and only while the widget exists.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.theme

Column {
    id: clock

    property int block: Theme.deskBlock
    property bool showDate: true

    spacing: Theme.sm

    SystemClock { id: sys; precision: SystemClock.Minutes }

    readonly property string hhmm: Qt.formatDateTime(sys.date, "hh:mm")

    // Digits 0-9, 3 columns x 5 rows, row by row; "1" = block.
    readonly property var glyphs: [
        "111101101101111", "001001001001001", "111001111100111", "111001111001111",
        "101101111001001", "111100111001111", "111100111101111", "111001001001001",
        "111101111101111", "111101111001111"
    ]
    readonly property string colon: "01010"   // 1 column x 5 rows
    // Unlit blocks: every block of "8" that the digit leaves off, drawn in
    // faded `textMuted` (same ghost colour as the bar's seven-segment "88").
    readonly property string ghost: "111101111101111"
    readonly property color unlit: Qt.rgba(Theme.textMuted.r, Theme.textMuted.g, Theme.textMuted.b, 0.1)

    Row {
        spacing: clock.block

        Repeater {
            model: clock.hhmm.split("")

            delegate: Grid {
                id: glyph
                required property string modelData
                readonly property bool isColon: modelData === ":"
                readonly property string bits: isColon ? clock.colon : clock.glyphs[Number(modelData)]

                columns: isColon ? 1 : 3

                Repeater {
                    model: glyph.bits.length
                    delegate: Rectangle {
                        required property int index
                        implicitWidth: clock.block
                        implicitHeight: clock.block
                        color: glyph.bits[index] === "1" ? Theme.accent
                             : !glyph.isColon && clock.ghost[index] === "1" ? clock.unlit
                             : "transparent"
                    }
                }
            }
        }
    }

    Text {
        visible: clock.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(sys.date, "yyyy-MM-dd")
        color: Theme.text
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize
        font.weight: Theme.weightBold
    }
}
