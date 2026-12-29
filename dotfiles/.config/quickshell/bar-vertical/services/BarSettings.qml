// services/BarSettings.qml
// The bar's own settings, edited in the control centre's Bar tab: size,
// shape, look, and which modules show. Saved in ~/.config/aneks/bar.json
// (kept across reboots, unlike Toggles), and picked up live by the bar.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    // Size and shape
    property alias thickness: saved.thickness      // px, whichever way the bar runs
    property alias gap: saved.gap                  // px from the screen edges
    property alias radius: saved.radius            // corner roundness
    property alias bgOpacity: saved.opacity        // background, 0.3 – 1
    // Look
    property alias outline: saved.outline          // thin accent border
    property alias reserve: saved.reserve          // windows keep clear of the bar
    property alias visualiser: saved.visualiser    // Cava bars beside the song
    // Modules switched off (ids from `modules` below)
    property alias hidden: saved.hidden

    readonly property var defaults: ({ thickness: 42, gap: 10, radius: 16, opacity: 1.0, outline: false, reserve: true, visualiser: true })

    // Every module the Bar tab can switch, in bar order. The control centre
    // button isn't listed: it's the way back into these settings.
    readonly property var modules: [
        { id: "logo", label: "Launcher", icon: "apps", group: "Start" },
        { id: "workspaces", label: "Workspaces", icon: "grid_view", group: "Start" },
        { id: "clock", label: "Clock", icon: "schedule", group: "Start" },
        { id: "weather", label: "Weather", icon: "partly_cloudy_day", group: "Start" },
        { id: "title", label: "Window title", icon: "title", group: "Start" },
        { id: "media", label: "Media", icon: "music_note", group: "Middle" },
        { id: "cat", label: "Tofu", icon: "pets", group: "Middle" },
        { id: "cpu", label: "CPU", icon: "memory", group: "Stats" },
        { id: "gpu", label: "GPU", icon: "developer_board", group: "Stats" },
        { id: "ram", label: "RAM", icon: "memory_alt", group: "Stats" },
        { id: "disk", label: "Disk", icon: "hard_drive", group: "Stats" },
        { id: "tray", label: "Tray", icon: "apps_outage", group: "Tools" },
        { id: "updates", label: "Updates", icon: "autorenew", group: "Tools" },
        { id: "git", label: "Git", icon: "commit", group: "Tools" },
        { id: "battery", label: "Battery", icon: "battery_full", group: "Tools" },
        { id: "capture", label: "Capture", icon: "screenshot_region", group: "Tools" },
        { id: "network", label: "Network", icon: "lan", group: "Status" },
        { id: "bluetooth", label: "Bluetooth", icon: "bluetooth", group: "Status" },
        { id: "volume", label: "Volume", icon: "volume_up", group: "Status" },
        { id: "notifications", label: "Notifications", icon: "notifications", group: "Status" }
    ]

    function shows(id) {
        return saved.hidden.indexOf(id) < 0;
    }
    function setShown(id, on) {
        const h = saved.hidden.filter(x => x !== id);
        if (!on)
            h.push(id);
        saved.hidden = h;
    }
    function reset() {
        for (const k in defaults)
            saved[k] = defaults[k];
        saved.hidden = [];
    }

    readonly property string configDir: Quickshell.env("HOME") + "/.config/aneks"
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", configDir])

    FileView {
        id: store
        path: root.configDir + "/bar.json"
        watchChanges: true
        printErrors: false               // no file until something is changed
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: saved
            property int thickness: 42
            property int gap: 10
            property int radius: 16
            property real opacity: 1.0
            property bool outline: false
            property bool reserve: true
            property bool visualiser: true
            property list<string> hidden: []
        }
    }
}
