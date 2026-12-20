// What this PC has, from machine.json (install/detect.sh; never tracked).
// Read once at start: no watcher, no timer, no process. Without the file every
// hardware feature is off, so nothing guesses at a device name.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/machine.json"
        blockLoading: true
    }
    readonly property var d: {
        try { return JSON.parse(file.text()); }
        catch (err) { console.warn("machine.json: run install/detect.sh (" + err + ")"); return {}; }
    }

    readonly property string backlight: d.backlight ?? ""
    readonly property string brightnessStep: d.brightnessStep ?? "5%"
    readonly property int brightnessMin: d.brightnessMin ?? 1
    readonly property string battery: d.battery ?? ""
    readonly property string batteryMode: d.batteryMode ?? "percent"   // or "voltage"
    readonly property bool touchpad: (d.touchpads ?? []).length > 0
}
