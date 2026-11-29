// cards/SystemCard.qml
// CPU, GPU, RAM and both drives, with a shortcut to btop.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    property var theme
    property var stats                  // services/Stats.qml

    function num(v, unit) { return v === null || v === undefined ? "--" : v + unit; }
    function gib(v) { return v === null || v === undefined ? "--" : (v >= 100 ? Math.round(v) : v.toFixed(1)) + " G"; }

    spacing: 14
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "monitoring"
        title: "System"
        subtitle: "Updated every few seconds"
        extras: [
            IconButton {
                theme: root.theme
                icon: "open_in_new"
                size: 30
                onClicked: Quickshell.execDetached(["kitty", "-e", "btop"])
            }
        ]
    }

    Column {
        Layout.fillWidth: true
        spacing: 14

        Meter {
            theme: root.theme
            icon: "memory"
            label: "CPU"
            value: root.num(root.stats?.cpu, "%") + "  ·  " + root.num(root.stats?.cpuTemp, "°C")
            fraction: (root.stats?.cpu ?? 0) / 100
        }
        Meter {
            theme: root.theme
            icon: "thermostat"
            label: "GPU"
            value: root.num(root.stats?.gpu, "%") + "  ·  " + root.num(root.stats?.gpuTemp, "°C")
            fraction: (root.stats?.gpu ?? 0) / 100
        }
        Meter {
            theme: root.theme
            icon: "developer_board"
            label: "GPU memory"
            value: root.stats?.gpuMem === null ? "--"
                 : (root.stats?.gpuMem / 1024).toFixed(1) + " / " + (root.stats?.gpuMemTotal / 1024).toFixed(1) + " G"
            fraction: root.stats?.gpuMemTotal ? root.stats?.gpuMem / root.stats?.gpuMemTotal : 0
        }
        Meter {
            theme: root.theme
            icon: "memory_alt"
            label: "RAM"
            value: root.gib(root.stats?.ram) + " / " + root.gib(root.stats?.ramTotal)
            fraction: root.stats?.ramTotal ? root.stats?.ram / root.stats?.ramTotal : 0
        }
        Meter {
            theme: root.theme
            icon: "home"
            label: "Home"
            value: root.stats?.home ? root.gib(root.stats?.home[0]) + " free" : "--"
            fraction: root.stats?.home ? 1 - root.stats?.home[0] / root.stats?.home[1] : 0
        }
        Meter {
            theme: root.theme
            visible: root.stats?.data !== null
            icon: "hard_drive"
            label: "Data"
            value: root.stats?.data ? root.gib(root.stats?.data[0]) + " free" : "--"
            fraction: root.stats?.data ? 1 - root.stats?.data[0] / root.stats?.data[1] : 0
        }
    }
}
