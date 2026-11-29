// Bar.qml
// The floating vertical bar. Top: launcher, workspaces, clock.
// Middle: media. Bottom: system stats, tray, status icons.
// Hovering or clicking an icon grows its card out of the bar (CardMorph.qml).
//
// Mouse on bar icons: hover = peek at the card, click = pin it open,
// middle-click = quick action (mute, play/pause, Bluetooth on/off),
// scroll = volume / next-previous track.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import Quickshell.Io
import "modules"

PanelWindow {
    id: bar

    property var theme
    property var stats                   // services/Stats.qml
    property var network                 // services/Network.qml
    property var media                   // services/Media.qml
    property var weather                 // services/Weather.qml
    property var notifications           // services/Notifications.qml
    property var toggles                 // services/Toggles.qml

    readonly property int gap: 8         // distance from the screen edges
    readonly property int barWidth: 46

    WlrLayershell.namespace: "bar-vertical"
    // While a card is pinned the window covers the screen, so a click anywhere
    // else closes it; otherwise it's just wide enough for a card to grow into.
    anchors { top: true; left: true; bottom: true; right: morph.pinned }
    implicitWidth: barWidth + gap + 560
    exclusiveZone: barWidth + gap / 2
    color: "transparent"
    WlrLayershell.keyboardFocus: morph.pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Only the bar and the card take the mouse; the rest passes through
    mask: Region {
        item: morph.pinned ? clickAway : bg
        Region { item: morph.region }
    }

    MouseArea {
        id: clickAway
        anchors.fill: parent
        enabled: morph.pinned
        onClicked: morph.close()
    }

    // ── Audio / Bluetooth state ─────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bar.sink] }
    readonly property int volume: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btOn: adapter ? adapter.enabled : false
    readonly property int btConnected: Bluetooth.devices.values.filter(d => d.connected).length

    function run(cmd) { Quickshell.execDetached(cmd); }

    // Keybind: qs ipc -p ~/.config/quickshell/bar-vertical call controlcentre toggle
    //          (or "open notifications", "open weather", ...)
    IpcHandler {
        target: "controlcentre"
        function toggle(): void { morph.openControl("home", controlCell); }
        function open(tab: string): void {
            if (!(morph.pinned && morph.kind === "control") || morph.controlTab !== tab)
                morph.openControl(tab || "home", controlCell);
        }
    }

    // Hook a bar icon up to its card
    function peek(cell, kind) { cell.hovered ? morph.hoverIn(kind, cell) : morph.hoverOut(); }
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
                id: logoCell
                theme: bar.theme
                icon: ""                       // NixOS logo (Nerd Font)
                iconFont: "JetBrainsMono Nerd Font"
                iconSize: 20
                tone: bar.theme.accent
                onClicked: bar.run(["qs", "ipc", "-p", Quickshell.shellDir, "call", "launcher", "toggle"])
                onRightClicked: morph.openControl("home", logoCell)
            }

            Workspaces {
                theme: bar.theme
                monitor: Hyprland.monitorFor(bar.screen)
            }

            Clock {
                id: clockCell
                theme: bar.theme
                active: morph.kind === "calendar"
                onHoveredChanged: bar.peek(clockCell, "calendar")
                onClicked: morph.toggle("calendar", clockCell)
            }

            WindowTitle { theme: bar.theme; maxLength: 150 }
        }

        // ── Middle ──────────────────────────────────────────────
        Item {
            id: middle
            anchors { top: top.bottom; bottom: bottomColumn.top; left: parent.left; right: parent.right; margins: 8 }
        }
        MediaCell {
            id: mediaCell
            anchors.centerIn: middle
            titleLength: Math.max(0, Math.min(170, middle.height - 60))
            theme: bar.theme
            media: bar.media
            active: morph.kind === "media"
            onHoveredChanged: bar.peek(mediaCell, "media")
            onClicked: morph.toggle("media", mediaCell)
            onMiddleClicked: bar.media.toggle()
        }

        // ── Bottom ──────────────────────────────────────────────
        Column {
            id: bottomColumn
            anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
            spacing: 6

            // System stats: all four share one card
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                BarCell {
                    id: cpuCell
                    theme: bar.theme
                    icon: "memory"
                    value: bar.stats.cpu === null ? "--" : bar.stats.cpu + "%"
                    tone: bar.stats.cpu >= 85 ? bar.theme.error : bar.theme.fg1
                    active: morph.kind === "system" && morph.target === cpuCell
                    onHoveredChanged: bar.peek(cpuCell, "system")
                    onClicked: morph.toggle("system", cpuCell)
                }
                BarCell {
                    id: gpuCell
                    theme: bar.theme
                    icon: "thermostat"
                    value: bar.stats.gpuTemp === null ? "--" : bar.stats.gpuTemp + "°"
                    tone: bar.stats.gpuTemp >= 80 ? bar.theme.error : bar.theme.fg1
                    active: morph.kind === "system" && morph.target === gpuCell
                    onHoveredChanged: bar.peek(gpuCell, "system")
                    onClicked: morph.toggle("system", gpuCell)
                }
                BarCell {
                    id: ramCell
                    theme: bar.theme
                    icon: "memory_alt"
                    value: bar.gib(bar.stats.ram)
                    tone: bar.stats.ramPercent >= 90 ? bar.theme.error : bar.theme.fg1
                    active: morph.kind === "system" && morph.target === ramCell
                    onHoveredChanged: bar.peek(ramCell, "system")
                    onClicked: morph.toggle("system", ramCell)
                }
                BarCell {
                    id: diskCell
                    theme: bar.theme
                    icon: "hard_drive"
                    value: bar.stats.home ? bar.gib(bar.stats.home[0]) : "--"   // free space
                    active: morph.kind === "system" && morph.target === diskCell
                    onHoveredChanged: bar.peek(diskCell, "system")
                    onClicked: morph.toggle("system", diskCell)
                    onMiddleClicked: Qt.openUrlExternally("file://" + Quickshell.env("HOME"))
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
                    id: netCell
                    theme: bar.theme
                    icon: bar.network.icon
                    value: bar.network.connected ? (bar.network.type === "wifi" ? bar.network.signal + "%" : "LAN") : "off"
                    dim: !bar.network.connected
                    tone: bar.network.vpn ? bar.theme.accent : bar.theme.fg1
                    active: morph.kind === "network"
                    onHoveredChanged: bar.peek(netCell, "network")
                    onClicked: morph.toggle("network", netCell)
                }
                BarCell {
                    id: btCell
                    theme: bar.theme
                    icon: !bar.btOn ? "bluetooth_disabled" : bar.btConnected > 0 ? "bluetooth_connected" : "bluetooth"
                    value: bar.btOn && bar.btConnected > 0 ? String(bar.btConnected) : ""
                    dim: !bar.btOn
                    active: morph.kind === "bluetooth"
                    onHoveredChanged: bar.peek(btCell, "bluetooth")
                    onClicked: morph.toggle("bluetooth", btCell)
                    onMiddleClicked: if (bar.adapter) bar.adapter.enabled = !bar.adapter.enabled
                }
                BarCell {
                    id: volCell
                    theme: bar.theme
                    icon: bar.muted ? "volume_off" : bar.volume > 50 ? "volume_up" : bar.volume > 0 ? "volume_down" : "volume_mute"
                    value: bar.muted ? "mute" : bar.volume + ""
                    dim: bar.muted
                    active: morph.kind === "volume"
                    onHoveredChanged: bar.peek(volCell, "volume")
                    onClicked: morph.toggle("volume", volCell)
                    onMiddleClicked: if (bar.sink && bar.sink.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                    onScrolled: d => {
                        if (bar.sink && bar.sink.audio)
                            bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + d * 0.05));
                    }
                }
                BarCell {
                    id: themeCell
                    theme: bar.theme
                    icon: "palette"
                    active: morph.kind === "control" && morph.target === themeCell
                    onClicked: morph.openControl("themes", themeCell)
                    onRightClicked: morph.openControl("wallpapers", themeCell)
                }
                BarCell {
                    id: bellCell
                    theme: bar.theme
                    icon: bar.notifications.dnd ? "notifications_off" : "notifications"
                    value: bar.notifications.history.length > 0 ? String(bar.notifications.history.length) : ""
                    tone: bar.notifications.history.length > 0 ? bar.theme.accent : bar.theme.fg1
                    dim: bar.notifications.dnd
                    active: morph.kind === "control" && morph.target === bellCell
                    onClicked: morph.openControl("notifications", bellCell)
                    onMiddleClicked: bar.notifications.dnd = !bar.notifications.dnd
                }
                BarCell {
                    id: controlCell
                    theme: bar.theme
                    icon: "tune"
                    active: morph.kind === "control" && morph.target === controlCell
                    onClicked: morph.openControl("home", controlCell)
                }
            }
        }
    }

    // ── Cards growing out of the bar ────────────────────────────
    CardMorph {
        id: morph
        anchors.fill: parent
        theme: bar.theme
        stats: bar.stats
        network: bar.network
        media: bar.media
        weather: bar.weather
        notifications: bar.notifications
        toggles: bar.toggles
        barRect: bg
    }
}
