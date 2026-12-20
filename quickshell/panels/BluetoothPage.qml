// Bluetooth: adapter power, connect/disconnect paired devices. Pairing stays in
// Blueman (Quickshell has no pairing agent), so this page never starts discovery.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.theme

ColumnLayout {
    id: page

    signal closeRequested()

    spacing: Theme.sm

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: Bluetooth.devices.values
        .filter(d => d.paired || d.connected)
        .sort((a, b) => b.connected - a.connected)

    PanelHeader {
        title: "Bluetooth"
        hasSwitch: page.adapter !== null
        checked: page.adapter?.enabled ?? false
        onToggled: page.togglePower()
    }

    // A soft rfkill block makes BlueZ refuse to power on: unblock first (user
    // click only), then enable once the adapter reports it is no longer blocked.
    property bool enablePending: false

    function togglePower(): void {
        if (!adapter) return;
        if (adapter.state === BluetoothAdapterState.Blocked) {
            enablePending = true;
            Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
        } else {
            adapter.enabled = !adapter.enabled;
        }
    }

    Connections {
        target: page.adapter
        function onStateChanged(): void {
            if (!page.enablePending || page.adapter.state === BluetoothAdapterState.Blocked) return;
            page.enablePending = false;
            page.adapter.enabled = true;
        }
    }

    Text {
        visible: page.adapter === null
        text: "No Bluetooth adapter"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    ListView {
        Layout.fillWidth: true
        implicitHeight: Math.min(count, 8) * Theme.rowLarge
        visible: (page.adapter?.enabled ?? false) && count > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: page.devices

        delegate: PanelRow {
            required property var modelData
            width: ListView.view.width
            implicitHeight: Theme.rowLarge
            glyph: modelData.connected ? Icons.btConnected : Icons.btOn
            glyphColor: modelData.connected ? Theme.accent : Theme.text
            label: modelData.name
            selected: modelData.connected
            detail: modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                  : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                  : modelData.connected
                    ? (modelData.batteryAvailable ? Math.round((modelData.battery > 1 ? modelData.battery / 100 : modelData.battery) * 100) + " %" : "Connected")
                    : ""
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
        }
    }

    PanelRow {
        Layout.fillWidth: true
        glyph: Icons.add
        label: "Pair new device…"
        detail: "Blueman"
        onClicked: {
            Quickshell.execDetached(["blueman-manager"]);
            page.closeRequested();
        }
    }
}
