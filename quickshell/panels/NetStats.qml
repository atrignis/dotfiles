// Lazy network details for the Wi-Fi page. Nothing runs until `active` is true
// (a connected row is expanded); everything stops and resets when it goes false.
//   - IP, prefix, gateway: two one-shot `ip -j` processes per activation (the
//     Networking module has no IP data). Argument lists, no shell, no secrets.
//   - Traffic: /sys/class/net/IFACE/statistics/{rx,tx}_bytes via FileView.
// POLL: one Timer, 1000 ms, only while active. Reason: sysfs counters send no
// change events and a rate needs two samples.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Item {
    id: stats

    property string iface: ""
    property bool active: false

    property string ip: ""
    property int prefix: 0
    property string gateway: ""
    property real rx: 0            // bytes, interface total since the driver loaded
    property real tx: 0
    property real rxRate: 0        // bytes per second
    property real txRate: 0

    property real lastRx: -1
    property real lastTx: -1
    property real lastMs: 0

    visible: false
    width: 0
    height: 0

    function reset(): void {
        ip = ""; prefix = 0; gateway = "";
        rx = 0; tx = 0; rxRate = 0; txRate = 0;
        lastRx = -1; lastTx = -1; lastMs = 0;
    }

    onActiveChanged: {
        if (active && iface !== "") {
            addr.running = true;
            route.running = true;
            rxFile.reload();
            txFile.reload();
        } else {
            reset();
        }
    }

    function sample(): void {
        const now = Date.now();
        if (lastRx >= 0 && now > lastMs) {
            const dt = (now - lastMs) / 1000;
            rxRate = Math.max(0, (rx - lastRx) / dt);
            txRate = Math.max(0, (tx - lastTx) / dt);
        }
        lastRx = rx;
        lastTx = tx;
        lastMs = now;
    }

    Timer {
        interval: 1000
        repeat: true
        running: stats.active && stats.iface !== ""
        onTriggered: {
            rxFile.reload();
            txFile.reload();
        }
    }

    FileView {
        id: rxFile
        path: stats.iface !== "" ? "/sys/class/net/" + stats.iface + "/statistics/rx_bytes" : ""
        onLoaded: {
            stats.rx = Number(text().trim());
            stats.sample();
        }
    }

    FileView {
        id: txFile
        path: stats.iface !== "" ? "/sys/class/net/" + stats.iface + "/statistics/tx_bytes" : ""
        onLoaded: stats.tx = Number(text().trim())
    }

    Process {
        id: addr
        command: ["ip", "-j", "addr", "show", "dev", stats.iface]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const info = JSON.parse(text)[0]?.addr_info ?? [];
                    const v4 = info.find(a => a.family === "inet");
                    stats.ip = v4?.local ?? "";
                    stats.prefix = v4?.prefixlen ?? 0;
                } catch (e) {
                    stats.ip = "";
                }
            }
        }
    }

    Process {
        id: route
        command: ["ip", "-j", "route", "show", "default", "dev", stats.iface]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    stats.gateway = JSON.parse(text)[0]?.gateway ?? "";
                } catch (e) {
                    stats.gateway = "";
                }
            }
        }
    }
}
