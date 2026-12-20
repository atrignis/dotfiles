// Backlight and battery, per machine (theme/Machine.qml). Brightness is read
// in-process with FileView (no process spawn).
//
// Brightness: no poll. Read at start, right after the bar changes it, and when
// the brightness keys call `qs ipc call brightness refresh` (hypr keybinds.lua).
// Battery, "percent" mode: UPower signals, no poll.
// POLL ("voltage" mode only): one Timer every 30000 ms. Reason: UPower has no
// voltage property and sysfs sends no change events; used where the fuel gauge
// reports a broken percentage (charge_now above charge_full).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.theme

Scope {
    id: stats

    property real brightness: 0     // 0..1, actual_brightness / max_brightness (linear)
    property real voltage: 0        // volts, voltage_now
    property real voltageDesign: 0  // volts, voltage_min_design (nominal pack voltage)
    readonly property bool hasBacklight: Machine.backlight !== ""
    readonly property string backlight: hasBacklight ? "/sys/class/backlight/" + Machine.backlight : ""
    readonly property bool byVoltage: Machine.batteryMode === "voltage"
    readonly property string batteryDir: Machine.battery !== "" && byVoltage
        ? "/sys/class/power_supply/" + Machine.battery : ""

    property real maxBrightness: 1

    // Li-ion: about 3.7 V nominal per cell; 11.1 V design -> 3 cells.
    readonly property int cells: voltageDesign > 0 ? Math.round(voltageDesign / 3.7) : 0
    // Rough charge estimate from voltage per cell (3.3 V empty .. 4.2 V full, linear).
    // Voltage sags under load, so it is approximate.
    readonly property real voltageLevel: cells > 0
        ? Math.max(0, Math.min(1, (voltage / cells - 3.3) / 0.9)) : 0

    // The system battery, whichever way it is measured.
    readonly property bool hasBattery: Machine.battery !== "" && (byVoltage ? voltage > 0 : true)
    readonly property real level: byVoltage ? voltageLevel
        : Math.max(0, Math.min(1, UPower.displayDevice.percentage))   // 0..1
    readonly property string levelText: byVoltage ? voltage.toFixed(1) : Math.round(level * 100).toString()
    readonly property string levelDetail: byVoltage
        ? voltage.toFixed(2) + " V, about " + Math.round(level * 100) + " %"
        : Math.round(level * 100) + " %"

    function setBrightness(arg: string): void {
        // arg: "+"/"-" (one step) or "N%" (linear).
        if (!hasBacklight) return;
        const step = Machine.brightnessStep;
        if (arg === "+") arg = step.endsWith("%") ? "+" + step : step + "+";
        else if (arg === "-") arg = step + "-";
        // Show a percent target at once (snapped to a hardware level), else the
        // slider falls back to the old value until the re-read below.
        else if (arg.endsWith("%"))
            brightness = Math.round(parseInt(arg) / 100 * maxBrightness) / maxBrightness;
        Quickshell.execDetached(["brightnessctl", "-d", Machine.backlight,
                                 "-n" + Machine.brightnessMin, "set", arg]);
        reread.restart();
    }

    IpcHandler {
        target: "brightness"
        function refresh(): void { bright.reload() }
    }

    Timer {
        interval: 30000
        running: stats.batteryDir !== ""
        repeat: true
        onTriggered: volts.reload()
    }

    // brightnessctl runs detached; read the new value shortly after it exits.
    Timer { id: reread; interval: 150; onTriggered: bright.reload() }

    FileView {
        id: maxBright
        path: stats.hasBacklight ? stats.backlight + "/max_brightness" : ""
        onLoaded: {
            stats.maxBrightness = Math.max(1, Number(text().trim()));
            bright.reload();
        }
    }

    FileView {
        id: bright
        path: stats.hasBacklight ? stats.backlight + "/actual_brightness" : ""
        onLoaded: stats.brightness = Number(text().trim()) / stats.maxBrightness
    }

    FileView {
        id: volts
        path: stats.batteryDir !== "" ? stats.batteryDir + "/voltage_now" : ""          // microvolts
        onLoaded: stats.voltage = Number(text().trim()) / 1e6
    }

    FileView {
        path: stats.batteryDir !== "" ? stats.batteryDir + "/voltage_min_design" : ""   // microvolts
        onLoaded: stats.voltageDesign = Number(text().trim()) / 1e6
    }
}
