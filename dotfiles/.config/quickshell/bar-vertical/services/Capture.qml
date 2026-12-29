// services/Capture.qml
// Screenshots and screen recording, with the tools already installed:
//   screenshots  hyprshot (grim + slurp), optionally straight into satty to
//                draw on; saved to ~/Pictures/Screenshots and copied
//   recording    gpu-screen-recorder (NVENC), saved to ~/Videos/Recordings
// The capture card (cards/CaptureCard.qml) and the bar's capture button use
// this; keybinds reach it through IPC (Bar.qml's "capture" target).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Item {
    id: root

    // ── Options (the card's switches; kept until the bar restarts) ──
    property bool edit: false            // screenshots open in satty first
    property int delay: 0                // seconds before a screenshot
    property bool desktopAudio: true     // recordings: what you hear
    property bool microphone: false      // recordings: the default mic

    readonly property string shotDir: Quickshell.env("HOME") + "/Pictures/Screenshots"
    readonly property string videoDir: Quickshell.env("HOME") + "/Videos/Recordings"

    // ── Recording state ──
    // The recording runs in scripts/screenrec.sh, in its own session, so a
    // bar restart (switching themes) doesn't stop it. While it's running,
    // $XDG_RUNTIME_DIR/screenrec.state holds "pid start-epoch file"; this
    // reads it every second, so a restarted bar picks the recording up again.
    property bool recording: false
    property string recordingFile: ""
    property real startedAt: 0           // seconds since the epoch
    property int elapsed: 0              // seconds
    readonly property string elapsedText: {
        const m = Math.floor(elapsed / 60), s = elapsed % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/screenrec.sh"
    readonly property string stateFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/screenrec.state"

    // a moment for the card to close first, so it isn't in the picture
    readonly property real settle: 0.35

    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    function stamp() { return Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss"); }

    // mode: "screen" (the monitor the pointer's on), "region" or "window"
    function screenshot(mode, editIt, delaySeconds) {
        const m = mode === "region" ? "region" : mode === "window" ? "window" : "output -m active";
        const wait = (delaySeconds ?? delay) + settle;
        const doEdit = editIt ?? edit;
        const file = "Screenshot_" + stamp() + ".png";
        const cmd = doEdit
            // satty: draw on it, then Ctrl+S saves (to the same folder) and
            // Ctrl+C / the copy button copies it
            ? `hyprshot -m ${m} --raw | satty --filename - --output-filename ${q(shotDir + "/Screenshot_%Y-%m-%d_%H-%M-%S.png")} --copy-command wl-copy --early-exit`
            : `hyprshot -m ${m} -o ${q(shotDir)} -f ${q(file)}`;
        Quickshell.execDetached(["sh", "-c", `mkdir -p ${q(shotDir)}; sleep ${wait}; ${cmd}`]);
    }

    // mode: "screen" (the focused monitor), "region" (drag a box) or
    // "window" (the desktop portal asks which window or screen)
    function record(mode) {
        if (recording) return;
        const file = videoDir + "/Recording_" + stamp() + ".mp4";
        const audio = desktopAudio && microphone ? "default_output|default_input"
                    : desktopAudio ? "default_output" : microphone ? "default_input" : "";
        const mon = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "screen";
        // its own session (setsid), after a moment for the card to close
        Quickshell.execDetached(["setsid", "-f", "sh", "-c", `sleep ${settle}; exec "$0" start "$1" "$2" "$3" "$4"`,
                                 script, mode || "screen", mon, audio, file]);
        stateCheck.restart();
    }

    // stop (the script sends SIGINT, so the file's finished properly)
    function stop() {
        Quickshell.execDetached([script, "stop"]);
    }
    function toggleRecording(mode) {
        if (recording) stop(); else record(mode || "screen");
    }

    FileView {
        id: stateView
        path: root.stateFile
        printErrors: false
        onLoaded: root.readState(text())
        onLoadFailed: root.readState("")
    }
    function readState(t) {
        const parts = String(t).trim().split(" ");
        const ok = parts.length >= 3 && parts[0] !== "";
        recording = ok;
        startedAt = ok ? Number(parts[1]) : 0;
        recordingFile = ok ? parts.slice(2).join(" ") : "";
        elapsed = ok ? Math.max(0, Math.round(Date.now() / 1000 - startedAt)) : 0;
    }
    // every second: is it still going, and for how long
    Timer {
        id: stateCheck
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: stateView.reload()
    }
}
