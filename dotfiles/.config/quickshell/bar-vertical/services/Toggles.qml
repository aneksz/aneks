// services/Toggles.qml
// Quick toggles for the control centre: night light (hyprsunset) and
// caffeine (blocks idle and sleep), plus power actions.
//
// Night light, caffeine and Do Not Disturb are saved (like bar2's
// ToggleState) in a file both bars share, so they survive a reload
// (changing theme reloads the bar) and switching bars. After a reboot they
// start off again.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property alias nightLight: saved.nightLightEnabled
    property alias caffeine: saved.caffeineEnabled
    property alias dnd: saved.dndEnabled
    property int nightLightTemperature: 4000
    property bool ready: false           // state read (and reset after a reboot)

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/aneks"
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", stateDir])

    FileView {
        id: store
        path: root.stateDir + "/toggles.json"
        watchChanges: true
        printErrors: false               // no file yet on the first run
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: bootCheck.running = true
        onLoadFailed: bootCheck.running = true
        JsonAdapter {
            id: saved
            property bool nightLightEnabled: false
            property bool caffeineEnabled: false
            property bool dndEnabled: false
            property string bootId: ""
        }
    }

    // A new boot starts with everything off (same as bar2)
    Process {
        id: bootCheck
        command: ["cat", "/proc/sys/kernel/random/boot_id"]
        stdout: StdioCollector {
            onStreamFinished: {
                const boot = text.trim();
                if (saved.bootId !== boot) {
                    saved.nightLightEnabled = false;
                    saved.caffeineEnabled = false;
                    saved.dndEnabled = false;
                    saved.bootId = boot;
                }
                // the sleep blocker ended with the old bar; start it again if caffeine is on
                inhibit.running = saved.caffeineEnabled;
                root.ready = true;
            }
        }
    }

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
