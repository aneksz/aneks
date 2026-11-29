// services/Toggles.qml
// Quick toggles for the control centre: night light (hyprsunset) and
// caffeine (blocks idle and sleep), plus power actions.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool nightLight: false
    property bool caffeine: false
    property int nightLightTemperature: 4000

    function toggleNightLight() {
        nightLight = !nightLight;
        Quickshell.execDetached(["sh", "-c", nightLight
            ? "hyprctl hyprsunset temperature " + nightLightTemperature + " && notify-send 'Night Light' 'On'"
            : "hyprctl hyprsunset identity && notify-send 'Night Light' 'Off'"]);
    }

    function toggleCaffeine() {
        caffeine = !caffeine;
        inhibit.running = caffeine;
        Quickshell.execDetached(["notify-send", "Stay Awake", caffeine ? "On" : "Off"]);
    }

    // Held open while caffeine is on; stopping the process lifts the block
    Process {
        id: inhibit
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=Quickshell",
                  "--why=Caffeine mode enabled", "--mode=block", "sleep", "infinity"]
    }

    // ── Power ───────────────────────────────────────────────────
    function power(action) {
        const cmds = {
            lock: ["quickshell", "-p", Quickshell.env("HOME") + "/.config/quickshell/lock/shell.qml"],
            suspend: ["systemctl", "suspend"],
            logout: ["hyprctl", "dispatch", "hl.dsp.exit()"],
            reboot: ["systemctl", "reboot"],
            poweroff: ["systemctl", "poweroff"]
        };
        if (cmds[action])
            Quickshell.execDetached(cmds[action]);
    }
}
