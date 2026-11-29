// cards/NetworkCard.qml
// Current connection, address and VPN state.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var network                // services/Network.qml

    spacing: 14
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.network.icon
        tone: root.network.connected ? root.theme.accent : root.theme.error
        title: root.network.connected ? root.network.name : "Disconnected"
        subtitle: !root.network.connected ? "No active connection"
                : root.network.type === "wifi" ? "Wi-Fi · " + root.network.signal + "% signal"
                : root.network.type === "ethernet" ? "Ethernet" : root.network.type
    }

    component InfoRow: RowLayout {
        property var theme
        property string label
        property string value
        Layout.fillWidth: true
        Text {
            text: parent.label
            color: parent.theme.fg1
            font { family: parent.theme.font; pixelSize: 12 }
        }
        Item { Layout.fillWidth: true }
        Text {
            text: parent.value
            color: parent.theme.fg
            font { family: parent.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: info.implicitHeight + 24
        radius: 12
        color: root.theme.surfaceAlt

        ColumnLayout {
            id: info
            anchors { fill: parent; margins: 12 }
            spacing: 8
            InfoRow { theme: root.theme; label: "Device"; value: root.network.device || "--" }
            InfoRow { theme: root.theme; label: "IP address"; value: root.network.ip || "--" }
            InfoRow { theme: root.theme; label: "Gateway"; value: root.network.gateway || "--" }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: "vpn_lock"
            color: root.network.vpn ? root.theme.accent : root.theme.inactive
            font { family: "Material Symbols Outlined"; pixelSize: 18 }
        }
        Text {
            Layout.fillWidth: true
            text: root.network.vpn ? "VPN connected" + (root.network.vpnName ? " · " + root.network.vpnName : "") : "VPN off"
            color: root.network.vpn ? root.theme.fg : root.theme.fg1
            elide: Text.ElideRight
            font { family: root.theme.font; pixelSize: 12 }
        }
    }
}
