// Logitech mouse and keyboard battery for the bar (MX Master 2S, MX Keys).
// The levels come from ../scripts/battery.sh (Solaar), which also writes
// them to ~/.cache/quickshell-battery/last. That file is watched, so a
// check run by the battery card shows up here too; on its own this checks
// every five minutes (the levels move in steps of weeks, not minutes).
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    // Same names the battery card asks Solaar for
    property string mouseMatch: "MX Master 2S"
    property string keyboardMatch: "MX Keys"
    property real lowAt: 0.2

    // { percent: 0–1, state: "DISCHARGING" … , online: bool }
    property var mouse: ({ percent: 0, state: "OFFLINE", online: false })
    property var keyboard: ({ percent: 0, state: "OFFLINE", online: false })

    readonly property var online: [
        Object.assign({ kind: "mouse", name: "Mouse" }, mouse),
        Object.assign({ kind: "keyboard", name: "Keyboard" }, keyboard)
    ].filter(d => d.online)
    // the device lowest on battery (null when neither answers)
    readonly property var lowest: online.length === 0 ? null
        : online.slice().sort((a, b) => a.percent - b.percent)[0]
    readonly property bool low: lowest !== null && lowest.percent <= lowAt && !charging(lowest)

    function charging(d) { return d.state === "CHARGING" || d.state === "RECHARGING" || d.state === "FULL"; }

    function parse(text) {
        for (const raw of String(text).split("\n")) {
            const line = raw.trim();
            const i = line.indexOf(":");
            if (i < 0) continue;
            const tag = line.slice(0, i);
            const parts = line.slice(i + 1).split("|");
            if (parts.length < 2) continue;
            const d = { percent: (parseFloat(parts[0]) || 0) / 100, state: parts[1], online: parts[1] !== "OFFLINE" };
            if (tag === "MOUSE") mouse = d;
            else if (tag === "KEYBOARD") keyboard = d;
        }
        warn("mouse", "Mouse", mouse);
        warn("keyboard", "Keyboard", keyboard);
    }

    // One notification each time a device runs low; again after it's charged
    property var warned: ({})
    function warn(kind, label, d) {
        if (!d.online) return;
        const w = Object.assign({}, warned);
        if (d.percent > 0 && d.percent <= lowAt && !charging(d)) {
            if (w[kind]) return;
            w[kind] = true;
            Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery",
                "-i", kind === "mouse" ? "input-mouse" : "input-keyboard",
                label + " battery low", (kind === "mouse" ? mouseMatch : keyboardMatch)
                    + " is at " + Math.round(d.percent * 100) + "%"]);
        } else if (d.percent > lowAt) {
            delete w[kind];
        } else return;
        warned = w;
    }

    FileView {
        id: cache
        path: Quickshell.env("HOME") + "/.cache/quickshell-battery/last"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.parse(text())
    }

    Process {
        id: check
        command: ["sh", "-c", 'timeout 25 "$HOME/.config/quickshell/scripts/battery.sh" "$1" "$2" >/dev/null', "sh",
            root.mouseMatch, root.keyboardMatch]
        onExited: cache.reload()
    }
    Timer {
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!check.running) check.running = true
    }
    function refresh() { if (!check.running) check.running = true; }
}
