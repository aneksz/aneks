// services/Stats.qml
// CPU, GPU, RAM and disk figures, refreshed every few seconds from
// scripts/stats.sh (one line of JSON). No visuals.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property int interval: 3000

    // null = unavailable; numbers otherwise
    property var cpu: null          // %
    property var cpuTemp: null      // °C
    property var gpu: null          // %
    property var gpuTemp: null      // °C
    property var gpuMem: null       // MiB
    property var gpuMemTotal: null  // MiB
    property var ram: null          // GiB used
    property var ramTotal: null     // GiB
    property var home: null         // [free GiB, size GiB]
    property var data: null
    property int uptime: 0          // seconds
    property string host: ""
    property string user: ""

    readonly property string uptimeText: {
        const d = Math.floor(uptime / 86400), h = Math.floor(uptime % 86400 / 3600), m = Math.floor(uptime % 3600 / 60);
        return d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m";
    }
    // Recent CPU / GPU load (0-100), oldest first, for the System page's chart
    readonly property int historyLength: 40
    property var cpuHistory: []
    property var gpuHistory: []
    function push(list, v) {
        const out = list.concat([v === null || v === undefined ? 0 : v]);
        return out.length > historyLength ? out.slice(out.length - historyLength) : out;
    }

    readonly property var ramPercent: ram !== null && ramTotal ? Math.round(ram / ramTotal * 100) : null

    Process {
        id: proc
        command: ["bash", Quickshell.shellDir + "/scripts/stats.sh"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    for (const k of ["uptime", "host", "user", "cpu", "cpuTemp", "gpu", "gpuTemp", "gpuMem", "gpuMemTotal", "ram", "ramTotal", "home", "data"])
                        root[k] = d[k] ?? null;
                    root.cpuHistory = root.push(root.cpuHistory, root.cpu);
                    root.gpuHistory = root.push(root.gpuHistory, root.gpu);
                } catch (e) {
                    console.warn("stats.sh: " + e);
                }
            }
        }
    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
