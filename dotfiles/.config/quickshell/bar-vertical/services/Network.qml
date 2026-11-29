// services/Network.qml
// Current connection from NetworkManager (scripts/net.sh). Refreshes on a
// timer and whenever `nmcli monitor` reports a change.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property string device: ""
    property string type: ""        // "ethernet", "wifi", ...
    property string name: ""        // connection name / SSID
    property int signal: 0          // Wi-Fi strength 0-100
    property string ip: ""
    property string gateway: ""
    property string vpnName: ""

    readonly property bool connected: device !== ""
    readonly property bool vpn: vpnName !== ""
    readonly property string icon: !connected ? "signal_disconnected"
                                 : type === "wifi" ? (signal > 66 ? "wifi" : signal > 33 ? "wifi_2_bar" : "wifi_1_bar")
                                 : "lan"

    function refresh() {
        if (!proc.running)
            proc.running = true;
    }

    Process {
        id: proc
        command: ["bash", Quickshell.shellDir + "/scripts/net.sh"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    root.device = d.device;
                    root.type = d.type;
                    root.name = d.name;
                    root.signal = d.signal;
                    root.ip = d.ip;
                    root.gateway = d.gateway;
                    root.vpnName = d.vpn;
                } catch (e) {
                    console.warn("net.sh: " + e);
                }
            }
        }
    }

    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: refreshDelay.restart() }
    }

    Timer { id: refreshDelay; interval: 500; onTriggered: root.refresh() }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
