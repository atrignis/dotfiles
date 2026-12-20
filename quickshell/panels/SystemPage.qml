// Battery (voltage), brightness, power profile and system usage. Event-driven (UPower state,
// power-profiles-daemon) plus SysStats voltage.
// POLL: usage Timer every 3000 ms, only while this page exists (panel open on
// this page). Reason: /proc and sysfs send no change events. In-process FileView
// reads. One short `sh` + `df` run when the page opens (disk use, sensor path).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.theme
import qs.bar

ColumnLayout {
    id: page

    required property SysStats stats

    spacing: Theme.sm

    readonly property var battery: UPower.displayDevice

    // ---- usage (only while open) ----
    property real cpu: 0
    property var threads: []        // 0..1 per hardware thread
    property real ghz: 0            // average over the threads
    property real temp: 0           // CPU package, degrees C (0 = no sensor)
    property string tempPath: ""
    property var mem: ({})          // /proc/meminfo, in KiB
    property string load: ""
    property real uptime: 0         // seconds
    property var disks: []          // { mount, used, size } in bytes
    property var previous: ({})     // cpu line name -> { idle, total }

    readonly property real memTotal: mem.MemTotal ?? 0
    readonly property real memUsed: memTotal - (mem.MemAvailable ?? memTotal)
    readonly property real swapTotal: mem.SwapTotal ?? 0
    readonly property real swapUsed: swapTotal - (mem.SwapFree ?? swapTotal)

    function gib(bytes: real): string {
        const g = bytes / 1073741824;
        return g.toFixed(g < 10 ? 1 : 0);
    }
    function amount(used: real, total: real): string {
        return gib(used) + " / " + gib(total) + " GiB";
    }
    function percent(v: real): string { return Math.round(v * 100) + " %" }
    function duration(s: real): string {
        const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60;
        return (d > 0 ? d + " d " : "") + (d > 0 || h > 0 ? h + " h " : "") + m + " min";
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            procStat.reload(); memInfo.reload(); cpuInfo.reload();
            loadAvg.reload(); upTime.reload();
            if (page.tempPath !== "") tempFile.reload();
        }
    }

    FileView {
        id: procStat
        path: "/proc/stat"
        onLoaded: {
            // "cpu[N]  user nice system idle iowait irq softirq steal ..."
            const seen = {};
            const each = [];
            for (const line of text().split("\n")) {
                if (!line.startsWith("cpu")) break;
                const parts = line.trim().split(/\s+/);
                const f = parts.slice(1, 9).map(Number);
                const now = { idle: f[3] + f[4], total: f.reduce((a, b) => a + b, 0) };
                const was = page.previous[parts[0]];
                const busy = was && now.total > was.total
                    ? Math.max(0, Math.min(1, 1 - (now.idle - was.idle) / (now.total - was.total))) : 0;
                seen[parts[0]] = now;
                if (parts[0] === "cpu") page.cpu = busy;
                else each.push(busy);
            }
            page.previous = seen;
            page.threads = each;
        }
    }

    FileView {
        id: memInfo
        path: "/proc/meminfo"
        onLoaded: {
            const values = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^(\w+):\s+(\d+)/);
                if (m) values[m[1]] = Number(m[2]);
            }
            page.mem = values;
        }
    }

    FileView {
        id: cpuInfo
        path: "/proc/cpuinfo"
        onLoaded: {
            const mhz = text().split("\n").filter(l => l.startsWith("cpu MHz"))
                              .map(l => Number(l.split(":")[1]));
            page.ghz = mhz.length ? mhz.reduce((a, b) => a + b, 0) / mhz.length / 1000 : 0;
        }
    }

    FileView {
        id: loadAvg
        path: "/proc/loadavg"
        onLoaded: page.load = text().split(" ").slice(0, 3).join("  ")
    }

    FileView {
        id: upTime
        path: "/proc/uptime"
        onLoaded: page.uptime = Number(text().split(" ")[0])
    }

    FileView {
        id: tempFile
        path: page.tempPath
        onLoaded: page.temp = Number(text().trim()) / 1000
    }

    // Once per opening. Thermal zone numbers can change between boots, so the CPU
    // package zone is looked up by type. df skips a mount that does not exist.
    Process {
        running: true
        command: ["sh", "-c", "grep -lx x86_pkg_temp /sys/class/thermal/thermal_zone*/type 2>/dev/null "
                            + "|| grep -lxE 'k10temp|zenpower' /sys/class/hwmon/hwmon*/name; "
                            + "df -B1 --output=used,size,target / \"$HOME/storage\""]
        stdout: StdioCollector {
            id: output
            onStreamFinished: {
                const found = [];
                for (const line of output.text.split("\n")) {
                    if (line.endsWith("/type")) {
                        page.tempPath = line.slice(0, -4) + "temp";
                        continue;
                    }
                    if (line.startsWith("/sys/class/hwmon/")) {
                        page.tempPath = line.slice(0, -4) + "temp1_input";
                        continue;
                    }
                    const m = line.match(/^\s*(\d+)\s+(\d+)\s+(\/.*)$/);
                    if (m && !found.some(d => d.mount === m[3]))
                        found.push({ mount: m[3], used: Number(m[1]), size: Number(m[2]) });
                }
                page.disks = found;
            }
        }
    }

    PanelHeader { title: "Battery"; visible: page.stats.hasBattery }

    PanelRow {
        Layout.fillWidth: true
        enabled: false
        visible: page.stats.hasBattery
        glyph: Icons.batteryLevels[Math.max(0, Math.min(9, Math.ceil(page.stats.level * 10) - 1))]
        label: page.stats.levelDetail
        detail: (page.battery?.state === UPowerDeviceState.Charging ? "Charging"
               : page.battery?.state === UPowerDeviceState.Discharging ? "Discharging"
               : page.battery?.state === UPowerDeviceState.FullyCharged ? "Full" : "")
              + (page.stats.voltageDesign > 0 ? "  ·  design " + page.stats.voltageDesign.toFixed(1) + " V" : "")
    }

    PanelHeader { title: "Brightness"; visible: page.stats.hasBacklight }

    PanelSlider {
        visible: page.stats.hasBacklight
        value: page.stats.brightness
        glyph: Icons.brightness
        // linear percent so the value read back matches the slider; 0 allowed
        onCommitted: v => page.stats.setBrightness(Math.round(v * 100) + "%")
    }

    PanelHeader { title: "Power mode" }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.xxs

        Chip {
            glyph: Icons.profileSaver
            text: "Saver"
            on: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Chip {
            glyph: Icons.profileBalanced
            text: "Balanced"
            on: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Chip {
            visible: PowerProfiles.hasPerformanceProfile
            glyph: Icons.profilePerformance
            text: "Performance"
            on: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
    }

    PanelHeader { title: "Usage" }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.sm

        StatTile {
            title: "CPU"
            value: page.percent(page.cpu)
            detail: page.ghz.toFixed(2) + " GHz"
                  + (page.temp > 0 ? "  ·  " + Math.round(page.temp) + " °C" : "")
            fraction: page.cpu
        }
        StatTile {
            title: "Memory"
            value: page.gib(page.memUsed * 1024) + " GiB"
            detail: "of " + page.gib(page.memTotal * 1024) + " GiB  ·  "
                  + page.percent(page.memTotal > 0 ? page.memUsed / page.memTotal : 0)
            fraction: page.memTotal > 0 ? page.memUsed / page.memTotal : 0
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.sm

        Repeater {
            model: page.disks
            delegate: StatRow {
                required property var modelData
                label: "Disk " + modelData.mount.replace(Quickshell.env("HOME"), "~")
                value: page.amount(modelData.used, modelData.size)
                fraction: modelData.size > 0 ? modelData.used / modelData.size : 0
            }
        }
        StatRow {
            label: "Threads"
            value: page.threads.map(v => Math.round(v * 100)).join("  ·  ") + " %"
        }
        StatRow {
            label: "Cache"
            value: page.gib(((page.mem.Cached ?? 0) + (page.mem.Buffers ?? 0)) * 1024) + " GiB"
        }
        StatRow {
            visible: page.swapTotal > 0
            label: "Swap"
            value: page.amount(page.swapUsed * 1024, page.swapTotal * 1024)
        }
        StatRow {
            label: "Load (1, 5, 15 min)"
            value: page.load
        }
        StatRow {
            label: "Uptime"
            value: page.duration(page.uptime)
        }
    }
}
