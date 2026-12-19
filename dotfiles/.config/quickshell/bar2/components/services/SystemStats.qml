// components/services/SystemStats.qml
// CPU, GPU, RAM, disk and uptime figures for the hub's System tab and the
// system panel. Polls every 8 s, or every 2 s while `fast` (the island is
// hovered or a system view is open); the slower readings (temperatures,
// disks, uptime) only run while fast.
// shell.qml re-exports these as root.cpuTemp etc., so components keep using
// those names.
import QtQuick
import Quickshell.Io

Item {
    id: stats
    visible: false

    property bool fast: false

    property string cpuTemp: "00°C"
    property string cpuUsage: "0%"
    property string gpuTemp: "00°C"
    property string systemUptime: "0m"
    property string dataUsage: "0 / 1"
    property string homeUsage: "0 / 1"
    property string ramUsage: "0B"
    property string ramTotal: "0B"

    function refresh() {
        cpuUsageCheck.running = true;
        ramCheck.running = true;
        if (fast) {
            cpuCheck.running = true;
            gpuCheck.running = true;
            uptimeCheck.running = true;
            diskCheck.running = true;
        }
    }

    Timer {
        interval: stats.fast ? 2000 : 8000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: stats.refresh()
    }

    Process {
        id: cpuCheck
        command: ["sh", "-c", "sensors -u k10temp-pci-00c3 | awk '/temp1_input:/ {print int($2)}'"]
        stdout: StdioCollector {
            onTextChanged: stats.cpuTemp = (text.trim() || "00") + "°C"
        }
    }
    Process {
        id: cpuUsageCheck
        command: ["sh", "-c", "read cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat; total1=$((user + nice + system + idle + iowait + irq + softirq + steal)); idle1=$((idle + iowait)); sleep 0.1; read cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat; total2=$((user + nice + system + idle + iowait + irq + softirq + steal)); idle2=$((idle + iowait)); total=$((total2 - total1)); idle=$((idle2 - idle1)); usage=$((100 * (total - idle) / total)); echo \"${usage}%\""]
        stdout: StdioCollector {
            onStreamFinished: stats.cpuUsage = text.trim() || "--"
        }
    }
    Process {
        id: gpuCheck
        command: ["sh", "-c", "nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits | head -n1"]
        stdout: StdioCollector {
            onTextChanged: {
                // Newer drivers print "41.00"; show whole degrees like the CPU
                const t = parseFloat(text);
                stats.gpuTemp = (isNaN(t) ? "00" : Math.round(t)) + "°C";
            }
        }
    }
    Process {
        id: uptimeCheck
        command: ["sh", "-c", "uptime -p | sed 's/up //; s/ hours,/h/; s/ minutes/m/'"]
        stdout: StdioCollector {
            onTextChanged: stats.systemUptime = text.trim()
        }
    }
    Process {
        id: diskCheck
        command: ["sh", "-c", "df -h | awk '$6==\"/mnt/data\" {print \"DATA:\" $3 \" / \" $2} $6==\"/home\" {print \"HOME:\" $3 \" / \" $2}'"]
        stdout: StdioCollector {
            onTextChanged: {
                stats.dataUsage = "0 / 1";
                stats.homeUsage = "0 / 1";
                for (const line of text.trim().split("\n")) {
                    if (line.startsWith("DATA:"))
                        stats.dataUsage = line.replace("DATA:", "");
                    if (line.startsWith("HOME:"))
                        stats.homeUsage = line.replace("HOME:", "");
                }
            }
        }
    }
    Process {
        id: ramCheck
        command: ["sh", "-c", "free -h --si | awk '/^Mem:/ {print $3 \" \" $2}' | sed 's/Gi/GB/g'"]
        stdout: StdioCollector {
            onTextChanged: {
                const parts = text.trim().split(/\s+/);
                if (parts.length >= 2) {
                    stats.ramUsage = parts[0];
                    stats.ramTotal = parts[1];
                }
            }
        }
    }
}
