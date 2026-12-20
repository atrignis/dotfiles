// Glyph table: one icon per meaning (design-language.md section 7).
// Code points are Material Design icons in Symbols Nerd Font Mono; each was
// checked present with fc-list ':charset=...' on 2026-11-30.
pragma Singleton
import QtQuick

QtObject {
    function g(cp: int): string { return String.fromCodePoint(cp) }

    readonly property string volHigh: g(0xF057E)
    readonly property string volMid: g(0xF0580)
    readonly property string volLow: g(0xF057F)
    readonly property string volMute: g(0xF075F)
    readonly property string brightness: g(0xF00E0)
    readonly property string wifiOff: g(0xF092E)
    readonly property var wifiLevels: [g(0xF092F), g(0xF091F), g(0xF0922), g(0xF0925), g(0xF0928)]
    readonly property string wired: g(0xF0200)
    readonly property string btOn: g(0xF00AF)
    readonly property string btConnected: g(0xF00B1)
    readonly property string btOff: g(0xF00B2)
    readonly property string batteryEmpty: g(0xF008E)
    readonly property string batteryCharging: g(0xF0084)
    // 10, 20 ... 90, 100 percent
    readonly property var batteryLevels: [g(0xF007A), g(0xF007B), g(0xF007C), g(0xF007D), g(0xF007E),
                                          g(0xF007F), g(0xF0080), g(0xF0081), g(0xF0082), g(0xF0079)]
    readonly property string power: g(0xF0425)
    readonly property string mic: g(0xF036C)
    readonly property string micOff: g(0xF036D)
    readonly property string lock: g(0xF033E)
    readonly property string sleep: g(0xF04B2)
    readonly property string logout: g(0xF0343)
    readonly property string reboot: g(0xF0709)
    readonly property string cpu: g(0xF0EE0)
    readonly property string memory: g(0xF035B)
    readonly property string profileSaver: g(0xF032A)
    readonly property string profileBalanced: g(0xF05D1)
    readonly property string profilePerformance: g(0xF04C5)
    readonly property string add: g(0xF0415)
    readonly property string check: g(0xF012C)
    readonly property string secured: g(0xF033D)
    readonly property string calendar: g(0xF00ED)
    readonly property string chevronDown: g(0xF0140)
    readonly property string chevronUp: g(0xF0143)   // fc-list checked 2026-12-13
    readonly property string widgets: g(0xF072C)     // fc-list checked 2026-12-13
    readonly property string chevronLeft: g(0xF0141)
    readonly property string chevronRight: g(0xF0142)
    readonly property string close: g(0xF0156)
    readonly property string restart: g(0xF0450)
    readonly property string help: g(0xF0625)   // fc-list checked 2026-12-13
    readonly property string image: g(0xF02E9)   // fc-list checked 2026-12-10
    readonly property string palette: g(0xF03D8)   // fc-list checked 2026-12-10
    // screenshot panel, fc-list checked 2026-12-13
    readonly property string distro: g(0xF303)     // Arch Linux logo, fc-list checked 2026-12-13
    readonly property string camera: g(0xF0100)
    readonly property string crop: g(0xF019E)
    readonly property string monitor: g(0xF0379)
    readonly property string windowFrame: g(0xF05B2)
    readonly property string pencil: g(0xF03EB)
    readonly property string play: g(0xF040A)
    readonly property string stop: g(0xF04DB)
    readonly property string folder: g(0xF024B)
    // settings window sidebar, fc-list checked 2026-12-20
    readonly property string font: g(0xF06D6)
    readonly property string cursor: g(0xF01C0)
    readonly property string barLayout: g(0xF06FD)
    readonly property string terminal: g(0xF018D)
    readonly property string keyboard: g(0xF030C)
    readonly property string bell: g(0xF009A)
    readonly property string mouse: g(0xF037D)
    readonly property string tiling: g(0xF056E)
}
