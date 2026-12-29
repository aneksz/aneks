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
    readonly property bool recording: recorder.running
    property string recordingFile: ""
    property int elapsed: 0              // seconds
    readonly property string elapsedText: {
        const m = Math.floor(elapsed / 60), s = elapsed % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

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
        const a = audio !== "" ? `-a ${q(audio)}` : "";
        const mon = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "screen";
        const target = mode === "region" ? `-w region -region "$r"`
                     : mode === "window" ? "-w portal"
                     : `-w ${q(mon)}`;
        // region: pick it first; cancelling (Esc) ends without recording
        const pick = mode === "region" ? `r=$(slurp -f '%wx%h+%x+%y') || exit 3; ` : "";
        recordingFile = file;
        elapsed = 0;
        recorder.command = ["sh", "-c",
            `mkdir -p ${q(videoDir)}; sleep ${settle}; ${pick}exec gpu-screen-recorder ${target} -f 60 -k auto -c mp4 ${a} -o ${q(file)}`];
        recorder.running = true;
    }

    // stop (SIGINT, so it finishes writing the file)
    function stop() {
        if (recorder.running) recorder.signal(2);
    }
    function toggleRecording(mode) {
        if (recording) stop(); else record(mode || "screen");
    }

    Process {
        id: recorder
        stderr: StdioCollector { id: recErr }
        onExited: (code, status) => {
            const f = root.recordingFile;
            root.recordingFile = "";
            if (code === 3) return;      // region picking was cancelled
            if (code === 0 || code === 130 || code === 2) {
                Quickshell.execDetached(["notify-send", "-a", "Screen recorder", "-i", "video-x-generic",
                    "Recording saved", f.replace(Quickshell.env("HOME"), "~")]);
            } else {
                const why = String(recErr.text || "").trim().split("\n").pop();
                Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Screen recorder",
                    "-i", "dialog-error", "Recording failed", why || ("gpu-screen-recorder exited with " + code)]);
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.recording
        onTriggered: root.elapsed += 1
    }
}
