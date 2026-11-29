// Bar.qml
// The floating vertical bar. Top: launcher, workspaces, clock.
// Middle: media. Bottom: system stats, tray, status icons.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import "modules"

PanelWindow {
    id: bar

    property var theme
    property var stats                   // services/Stats.qml
    property var network                 // services/Network.qml
    property var media                   // services/Media.qml

    readonly property int gap: 8         // distance from the screen edges
    readonly property int barWidth: 46

    WlrLayershell.namespace: "bar-vertical"
    anchors { top: true; left: true; bottom: true }
    implicitWidth: barWidth + gap
    exclusiveZone: barWidth + gap / 2
    color: "transparent"

    // ── Audio / Bluetooth state ─────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bar.sink] }
    readonly property int volume: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btOn: adapter ? adapter.enabled : false
    readonly property int btConnected: Bluetooth.devices.values.filter(d => d.connected).length

    function run(cmd) { Quickshell.execDetached(cmd); }
    function gib(v) { return v === null || v === undefined ? "--" : (v >= 100 ? Math.round(v) : v.toFixed(1)) + "G"; }

    // ── Background ──────────────────────────────────────────────
    Rectangle {
        id: bg
        x: bar.gap
        y: bar.gap
        width: bar.barWidth
        height: parent.height - bar.gap * 2
        radius: 16
        color: bar.theme.bg
        border.width: 1
        border.color: Qt.rgba(bar.theme.fg.r, bar.theme.fg.g, bar.theme.fg.b, 0.06)

        // ── Top ─────────────────────────────────────────────────
        Column {
            id: top
            anchors { top: parent.top; topMargin: 6; horizontalCenter: parent.horizontalCenter }
            spacing: 6

            BarCell {
                theme: bar.theme
                icon: ""                       // NixOS logo (Nerd Font)
                iconFont: "JetBrainsMono Nerd Font"
                iconSize: 20
                tone: bar.theme.accent
                onClicked: bar.run(["qs", "ipc", "-p", Quickshell.shellDir, "call", "launcher", "toggle"])
            }

            Workspaces {
                theme: bar.theme
                monitor: Hyprland.monitorFor(bar.screen)
            }

            Clock { theme: bar.theme }
        }

        // ── Middle ──────────────────────────────────────────────
        MediaCell {
            anchors.centerIn: parent
            theme: bar.theme
            media: bar.media
            onClicked: bar.media.toggle()
        }

        // ── Bottom ──────────────────────────────────────────────
        Column {
            anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
            spacing: 6

            // System stats
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                BarCell {
                    theme: bar.theme
                    icon: "memory"
                    value: bar.stats.cpu === null ? "--" : bar.stats.cpu + "%"
                    tone: bar.stats.cpu >= 85 ? bar.theme.error : bar.theme.fg1
                    onClicked: bar.run(["kitty", "-e", "btop"])
                }
                BarCell {
                    theme: bar.theme
                    icon: "thermostat"
                    value: bar.stats.gpuTemp === null ? "--" : bar.stats.gpuTemp + "°"
                    tone: bar.stats.gpuTemp >= 80 ? bar.theme.error : bar.theme.fg1
                    onClicked: bar.run(["kitty", "-e", "btop"])
                }
                BarCell {
                    theme: bar.theme
                    icon: "memory_alt"
                    value: bar.gib(bar.stats.ram)
                    tone: bar.stats.ramPercent >= 90 ? bar.theme.error : bar.theme.fg1
                    onClicked: bar.run(["kitty", "-e", "btop"])
                }
                BarCell {
                    theme: bar.theme
                    icon: "hard_drive"
                    value: bar.stats.home ? bar.gib(bar.stats.home[0]) : "--"   // free space
                    onClicked: Qt.openUrlExternally("file://" + Quickshell.env("HOME"))
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 18; height: 1
                color: bar.theme.inactive
                opacity: 0.4
            }

            Tray { theme: bar.theme; window: bar }

            // Status
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                BarCell {
                    theme: bar.theme
                    icon: bar.network.icon
                    value: bar.network.connected ? (bar.network.type === "wifi" ? bar.network.signal + "%" : "LAN") : "off"
                    dim: !bar.network.connected
                    tone: bar.network.vpn ? bar.theme.accent : bar.theme.fg1
                }
                BarCell {
                    theme: bar.theme
                    icon: !bar.btOn ? "bluetooth_disabled" : bar.btConnected > 0 ? "bluetooth_connected" : "bluetooth"
                    value: bar.btOn && bar.btConnected > 0 ? String(bar.btConnected) : ""
                    dim: !bar.btOn
                    onClicked: if (bar.adapter) bar.adapter.enabled = !bar.adapter.enabled
                }
                BarCell {
                    theme: bar.theme
                    icon: bar.muted ? "volume_off" : bar.volume > 50 ? "volume_up" : bar.volume > 0 ? "volume_down" : "volume_mute"
                    value: bar.muted ? "mute" : bar.volume + ""
                    dim: bar.muted
                    onClicked: if (bar.sink && bar.sink.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                    onScrolled: d => {
                        if (bar.sink && bar.sink.audio)
                            bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + d * 0.05));
                    }
                }
            }
        }
    }
}
