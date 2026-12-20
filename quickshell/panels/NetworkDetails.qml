// Expanded info for one Wi-Fi row. Created by a Loader only while the row is
// expanded, so it costs nothing otherwise. Data comes from the network object
// (signal, security, state) and, for the connected one, from NetStats.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.theme

ColumnLayout {
    id: details

    required property var network
    required property var stats
    property string mac: ""
    property bool confirmForget: false
    signal editPassword()
    signal forget()

    spacing: Theme.xxs

    function unit(v: real): real { return v > 1 ? v / 100 : v }

    function bytes(b: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++; }
        return b.toFixed(i === 0 ? 0 : b < 10 ? 2 : 1) + " " + u[i];
    }

    component Line: RowLayout {
        id: line
        required property string name
        required property string value
        Layout.fillWidth: true
        visible: value !== ""
        spacing: Theme.sm
        Text {
            text: line.name
            color: Theme.textMuted
            font.family: Theme.fontUi
            font.pixelSize: Theme.fontSmall
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: line.value
            elide: Text.ElideRight
            color: Theme.text
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSmall
        }
    }

    Line { name: "Signal"; value: Math.round(details.unit(details.network.signalStrength) * 100) + " %" }
    Line { name: "Security"; value: WifiSecurityType.toString(details.network.security) }
    Line { name: "Status"; value: ConnectionState.toString(details.network.state) + (details.network.known ? ", saved" : "") }

    // connected only
    Line { name: "MAC"; value: details.network.connected ? details.mac : "" }
    Line {
        name: "IP"
        value: details.network.connected && details.stats.ip !== ""
            ? details.stats.ip + "/" + details.stats.prefix : ""
    }
    Line { name: "Gateway"; value: details.network.connected ? details.stats.gateway : "" }
    Line {
        name: "Down"
        value: details.network.connected
            ? details.bytes(details.stats.rxRate) + "/s  ·  " + details.bytes(details.stats.rx) : ""
    }
    Line {
        name: "Up"
        value: details.network.connected
            ? details.bytes(details.stats.txRate) + "/s  ·  " + details.bytes(details.stats.tx) : ""
    }
    Text {
        visible: details.network.connected
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignRight
        text: "totals since boot"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    RowLayout {
        visible: details.network.known
        Layout.fillWidth: true
        Layout.topMargin: Theme.xs
        spacing: Theme.xs

        PanelRow {
            visible: details.network.security !== WifiSecurityType.Open
            Layout.fillWidth: true
            label: "Change password"
            onClicked: details.editPassword()
        }
        PanelRow {
            Layout.fillWidth: true
            label: details.confirmForget ? "Click again to forget" : "Forget"
            glyphColor: Theme.error
            onClicked: {
                if (details.confirmForget)
                    details.forget();
                else
                    details.confirmForget = true;
            }
        }
    }
}
