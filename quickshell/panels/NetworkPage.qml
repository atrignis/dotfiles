// Wi-Fi through NetworkManager (Quickshell.Networking). No nmcli, no nmSettings.
// forget() only from the user's click on "Forget" (second click confirms) or
// "Change password" (forget, then the masked prompt). Scanning is on only while
// this page exists and is switched off when it is destroyed (page change or close).
// Row details (arrow button) are created lazily; see NetworkDetails/NetStats.
// Connect happens only on a click; a new secured network asks for its password
// in a masked field that is cleared on submit, cancel or close and never logged.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.theme

ColumnLayout {
    id: page

    spacing: Theme.sm

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property var pskTarget: null       // network waiting for a password
    property string failure: ""
    property var expanded: null        // row showing details (one at a time)

    // Live traffic/IP data only for an expanded connected row; idle otherwise.
    NetStats {
        id: netStats
        iface: page.wifi?.name ?? ""
        active: page.expanded !== null && page.expanded.connected
    }

    function unit(v: real): real { return v > 1 ? v / 100 : v }

    // connected first, then strongest; hidden (empty-name) networks skipped
    readonly property var networks: (wifi?.networks.values ?? [])
        .filter(n => n.name !== "")
        .sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength))

    onWifiChanged: if (wifi) wifi.scannerEnabled = true
    Component.onCompleted: if (wifi) wifi.scannerEnabled = true
    Component.onDestruction: {
        if (wifi) wifi.scannerEnabled = false;
        psk.text = "";
    }

    function activate(net: var): void {
        failure = "";
        if (net.connected) {
            net.disconnect();
        } else if (net.known || net.security === WifiSecurityType.Open) {
            net.connect();
        } else {
            pskTarget = net;
            psk.text = "";
            psk.forceActiveFocus();
        }
    }

    function submitPsk(): void {
        if (pskTarget && psk.text.length > 0)
            pskTarget.connectWithPsk(psk.text);
        psk.text = "";
        pskTarget = null;
    }

    function toggleExpanded(net: var): void {
        expanded = expanded === net ? null : net;
    }

    // Wrong password saved: drop the saved profile (user click only), then ask again.
    function editPassword(net: var): void {
        failure = "";
        net.forget();
        pskTarget = net;
        psk.text = "";
        psk.forceActiveFocus();
    }

    function forgetNetwork(net: var): void {
        failure = "";
        net.forget();
        expanded = null;
    }

    // No scan method in the module: restart the scanner (off, then on next tick).
    function rescan(): void {
        if (!wifi) return;
        wifi.scannerEnabled = false;
        Qt.callLater(() => { if (page.wifi) page.wifi.scannerEnabled = true; });
    }

    function cancelPsk(): void {
        psk.text = "";
        pskTarget = null;
    }

    PanelHeader {
        title: "Wi-Fi"
        hasSwitch: true
        hasRefresh: page.wifi !== null && Networking.wifiEnabled
        onRefresh: page.rescan()
        checked: Networking.wifiEnabled
        onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
    }

    Text {
        visible: !Networking.wifiHardwareEnabled
        text: "Wi-Fi is blocked by the hardware switch"
        color: Theme.warning
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    ListView {
        id: list
        Layout.fillWidth: true
        // grows with an expanded row; capped so the panel stays on screen
        implicitHeight: Math.min(contentHeight, 8 * Theme.rowLarge + 160)
        visible: Networking.wifiEnabled && count > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: 0
        model: page.networks

        delegate: ColumnLayout {
            id: netItem
            required property var modelData
            readonly property bool open: page.expanded === modelData
            width: ListView.view.width
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.xxs

                PanelRow {
                    id: netRow
                    Layout.fillWidth: true
                    implicitHeight: Theme.rowLarge
                    glyph: Icons.wifiLevels[Math.min(4, Math.floor(page.unit(netItem.modelData.signalStrength) * 5))]
                    label: netItem.modelData.name
                    selected: netItem.modelData.connected
                    detail: netItem.modelData.stateChanging ? "Working…"
                          : netItem.modelData.connected ? "Connected"
                          : netItem.modelData.known ? "Saved"
                          : netItem.modelData.security === WifiSecurityType.Open ? "Open" : Icons.secured
                    onClicked: page.activate(netItem.modelData)
                }

                // expand arrow: points right, down when open
                PanelRow {
                    implicitWidth: Theme.rowLarge
                    implicitHeight: Theme.rowLarge
                    glyph: netItem.open ? Icons.chevronDown : Icons.chevronRight
                    onClicked: page.toggleExpanded(netItem.modelData)
                }
            }

            // created only while expanded: no cost for collapsed rows
            Loader {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.md
                Layout.rightMargin: Theme.sm
                Layout.bottomMargin: Theme.sm
                active: netItem.open
                visible: active
                sourceComponent: NetworkDetails {
                    network: netItem.modelData
                    stats: netStats
                    mac: page.wifi?.address ?? ""
                    onEditPassword: page.editPassword(netItem.modelData)
                    onForget: page.forgetNetwork(netItem.modelData)
                }
            }

            Connections {
                target: netItem.modelData
                function onConnectionFailed(reason: int): void {
                    page.failure = netItem.modelData.name + ": " + ConnectionFailReason.toString(reason);
                }
            }
        }
    }

    Text {
        visible: Networking.wifiEnabled && list.count === 0
        text: "Searching…"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    // ---- password prompt (only for a new secured network) ----
    ColumnLayout {
        visible: page.pskTarget !== null
        Layout.fillWidth: true
        spacing: Theme.xs

        Text {
            text: "Password for " + (page.pskTarget?.name ?? "")
            color: Theme.text
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSize
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.rowLarge
            radius: Theme.radius
            color: Theme.base
            border.width: Theme.focusLine
            border.color: psk.activeFocus ? Theme.accent : Theme.border

            TextInput {
                id: psk
                anchors { fill: parent; leftMargin: Theme.sm; rightMargin: Theme.sm }
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                color: Theme.text
                selectionColor: Theme.selection
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSize
                onAccepted: page.submitPsk()
                Keys.onEscapePressed: page.cancelPsk()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.xs
            PanelRow { Layout.fillWidth: true; label: "Cancel"; onClicked: page.cancelPsk() }
            PanelRow { Layout.fillWidth: true; label: "Connect"; glyph: Icons.check; onClicked: page.submitPsk() }
        }
    }

    Text {
        visible: page.failure !== ""
        Layout.fillWidth: true
        text: page.failure
        wrapMode: Text.Wrap
        color: Theme.error
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }
}
