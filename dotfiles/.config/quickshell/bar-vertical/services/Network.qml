// services/Network.qml
// Current connection from NetworkManager: type, name and Wi-Fi signal.
// Refreshes on a timer and whenever `nmcli monitor` reports a change.
import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool connected: false
    property string type: ""        // "ethernet", "wifi", "vpn", ...
    property string name: ""        // connection name / SSID
    property int signal: 0          // Wi-Fi strength 0-100
    property bool vpn: false

    readonly property string icon: !connected ? "signal_disconnected"
                                 : type === "wifi" ? (signal > 66 ? "wifi" : signal > 33 ? "wifi_2_bar" : "wifi_1_bar")
                                 : "lan"

    function refresh() {
        if (!proc.running)
            proc.running = true;
    }

    // TYPE:STATE:CONNECTION per device, then the in-use Wi-Fi signal
    Process {
        id: proc
        command: ["sh", "-c", "nmcli -t -f TYPE,STATE,CONNECTION device; echo @@; nmcli -t -f IN-USE,SIGNAL device wifi 2>/dev/null | grep '^\\*'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [devs, wifi] = text.split("@@");
                let best = null, vpn = false;
                for (const line of devs.trim().split("\n")) {
                    const [type, state, ...rest] = line.split(":");
                    if (!state || !state.startsWith("connected"))
                        continue;
                    if (type === "wireguard" || type === "tun" || type === "vpn") {
                        vpn = true;
                        continue;
                    }
                    if (type === "loopback" || type === "bridge")
                        continue;
                    if (!best || (best.type !== "ethernet" && type === "ethernet"))
                        best = { type: type, name: rest.join(":") };
                }
                root.vpn = vpn;
                root.connected = !!best;
                root.type = best ? best.type : "";
                root.name = best ? best.name : "";
                const sig = parseInt((wifi || "").split(":")[1]);
                root.signal = isNaN(sig) ? 0 : sig;
            }
        }
    }

    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: refreshDelay.restart() }
    }

    Timer { id: refreshDelay; interval: 400; onTriggered: root.refresh() }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
}
