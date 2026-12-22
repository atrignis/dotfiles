// Keyboard layout, network, Bluetooth, volume, brightness and battery cells.
// All event-driven (NetworkManager, BlueZ, PipeWire, UPower signals) except
// brightness and battery voltage, which come from SysStats (see there).
// Direct actions here: wheel on volume/brightness, middle-click mute.
// Left click opens the matching page of the system panel.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.theme

GridLayout {
    id: status

    required property SysStats stats
    required property BarConfig config
    signal pageRequested(string name)

    Layout.alignment: Qt.AlignCenter
    flow: Theme.barVertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rows: Theme.barVertical ? -1 : 1
    columns: Theme.barVertical ? 1 : -1
    rowSpacing: Theme.xxs
    columnSpacing: Theme.xxs

    // Scale of percentage/signalStrength (0..1 or 0..100) is not documented
    // in the qmltypes: accept both until checked at runtime.
    function unit(v: real): real { return v > 1 ? v / 100 : v }

    // ---- keyboard layout (hidden while only one is configured) ----
    BarCell {
        visible: KbLayout.count > 1 && status.config.get("show.keyboard", true)
        glyph: KbLayout.code
        glyphIsText: true
        tipName: "Keyboard"
        tipText: KbLayout.name + " · click or scroll to switch"
        onClicked: button => { if (button === Qt.LeftButton) KbLayout.next(); }
        onScrolled: KbLayout.next()
    }

    // ---- network ----
    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wiredDevice: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifiNet: wifiDevice?.networks.values.find(n => n.connected) ?? null

    BarCell {
        visible: status.config.get("show.network", true)
        glyph: status.wiredDevice ? Icons.wired
             : !Networking.wifiEnabled || !status.wifiNet ? Icons.wifiOff
             : Icons.wifiLevels[Math.min(4, Math.floor(status.unit(status.wifiNet.signalStrength) * 5))]
        glyphColor: status.wiredDevice || status.wifiNet ? Theme.text : Theme.textMuted
        tipName: status.wiredDevice ? "Wired" : "Wi-Fi"
        tipText: status.wiredDevice ? "connected"
               : !Networking.wifiEnabled ? "off"
               : !status.wifiNet ? "not connected"
               : status.wifiNet.name + " · " + Math.round(status.unit(status.wifiNet.signalStrength) * 100) + " %"
        onClicked: button => { if (button === Qt.LeftButton) status.pageRequested("network"); }
    }

    // ---- bluetooth ----
    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)

    BarCell {
        visible: status.btAdapter !== null && status.config.get("show.bluetooth", true)
        glyph: !status.btAdapter?.enabled ? Icons.btOff
             : status.btConnected ? Icons.btConnected : Icons.btOn
        glyphColor: status.btConnected ? Theme.accent
                  : status.btAdapter?.enabled ? Theme.text : Theme.textMuted
        tipName: "Bluetooth"
        tipText: !status.btAdapter?.enabled ? "off"
               : status.btConnected ? Bluetooth.devices.values.filter(d => d.connected).map(d => d.name).join(", ")
               : "no device connected"
        onClicked: button => { if (button === Qt.LeftButton) status.pageRequested("bluetooth"); }
    }

    // ---- volume ----
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? true

    PwObjectTracker { objects: [status.sink] }   // needed for live audio values

    BarCell {
        visible: status.config.get("show.volume", true)
        glyph: status.muted ? Icons.volMute
             : status.volume >= 0.66 ? Icons.volHigh
             : status.volume >= 0.33 ? Icons.volMid : Icons.volLow
        glyphColor: status.muted ? Theme.textMuted : Theme.text
        label: status.muted || !status.config.get("label.volume", true) ? "" : Math.round(status.volume * 100).toString()
        tipName: "Volume"
        tipText: (status.muted ? "muted" : Math.round(status.volume * 100) + " %")
               + " · scroll to adjust, middle-click to " + (status.muted ? "unmute" : "mute")
        onScrolled: steps => {
            if (status.sink?.audio)   // 5 % steps, capped at 100 % like the -l 1 key bind
                status.sink.audio.volume = Math.max(0, Math.min(1, status.volume + steps * 0.05));
        }
        onClicked: button => {
            if (button === Qt.MiddleButton && status.sink?.audio)
                status.sink.audio.muted = !status.muted;
            else if (button === Qt.LeftButton)
                status.pageRequested("audio");
        }
    }

    // ---- brightness ----
    BarCell {
        visible: status.stats.hasBacklight && status.config.get("show.brightness", true)
        glyph: Icons.brightness
        label: status.config.get("label.brightness", true) ? Math.round(status.stats.brightness * 100).toString() : ""
        tipName: "Brightness"
        tipText: Math.round(status.stats.brightness * 100) + " % · scroll to adjust"
        onScrolled: steps => status.stats.setBrightness(steps > 0 ? "+" : "-")
        onClicked: button => { if (button === Qt.LeftButton) status.pageRequested("system"); }
    }

    // ---- battery: percentage, or voltage where the percentage is broken ----
    // UPower gives the state (charging or not) either way; see SysStats.
    readonly property var battery: UPower.displayDevice
    readonly property real charge: status.stats.level
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
                                   || battery?.state === UPowerDeviceState.FullyCharged

    BarCell {
        visible: status.stats.hasBattery && status.config.get("show.battery", true)
        glyph: status.charging ? Icons.batteryCharging
             : status.charge < 0.05 ? Icons.batteryEmpty
             : Icons.batteryLevels[Math.max(0, Math.min(9, Math.ceil(status.charge * 10) - 1))]
        glyphColor: status.charging ? Theme.success
                  : status.charge <= 0.15 ? Theme.error
                  : status.charge <= 0.30 ? Theme.warning : Theme.text
        label: status.config.get("label.battery", true) ? status.stats.levelText : ""
        tipName: "Battery"
        tipText: status.stats.levelDetail + " · "
               + (status.battery?.state === UPowerDeviceState.FullyCharged ? "full"
                  : status.charging ? "charging" : "on battery")
        onClicked: button => { if (button === Qt.LeftButton) status.pageRequested("system"); }
    }
}
