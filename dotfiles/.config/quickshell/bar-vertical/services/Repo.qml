// services/Repo.qml
// Counts for the bar's git and update icons, the same checks bar2 runs:
// uncommitted files and unpushed commits in ~/Projects/aneks, and pending
// NixOS (or Arch) + Flatpak updates. Sends the "Updates available" toast
// when the count goes from none to some.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property int gitChanges: 0
    property int gitAhead: 0
    property int systemUpdates: 0
    property int flatpakUpdates: 0
    readonly property int updates: systemUpdates + flatpakUpdates

    function checkGit() { if (!gitProc.running) gitProc.running = true; }
    function checkUpdates() {
        if (!systemProc.running) systemProc.running = true;
        if (!flatpakProc.running) flatpakProc.running = true;
    }

    Process {
        id: gitProc
        command: ["bash", "-c", 'cd "$HOME/Projects/aneks" 2>/dev/null || exit 0\n' +
            'git status --porcelain | wc -l\n' +
            'git rev-list --count @{u}..HEAD 2>/dev/null || echo 0']
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split("\n");
                root.gitChanges = parseInt(v[0]) || 0;
                root.gitAhead = parseInt(v[1]) || 0;
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.checkGit() }

    Process {
        id: systemProc
        command: ["sh", "-c", "if [ -e /etc/NIXOS ]; then nixos-update-list | wc -l; else checkupdates 2>/dev/null | wc -l; fi"]
        stdout: StdioCollector { onStreamFinished: root.systemUpdates = parseInt(text.trim()) || 0 }
    }
    Process {
        id: flatpakProc
        command: ["sh", "-c", "flatpak remote-ls --updates 2>/dev/null | wc -l"]
        stdout: StdioCollector { onStreamFinished: root.flatpakUpdates = parseInt(text.trim()) || 0 }
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.checkUpdates() }

    // Toast once when updates appear (not on every recount). What was last
    // announced is kept in the session's runtime folder and shared with bar2,
    // so switching bars or a reload (theme change) doesn't announce them again;
    // a new login or a reboot starts fresh.
    FileView {
        id: notifiedStore
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/aneks-updates-notified"
        blockLoading: true
        printErrors: false
    }
    onUpdatesChanged: toastDelay.restart()
    Timer {
        id: toastDelay
        interval: 3000
        onTriggered: {
            const n = root.updates;
            notifiedStore.reload();
            const notified = parseInt(notifiedStore.text()) || 0;
            if (n > 0 && notified === 0)
                Quickshell.execDetached(["notify-send", "-a", "Update Center", "-i", "system-software-update",
                    "Updates available", n + (n === 1 ? " update is" : " updates are") + " ready to install"]);
            notifiedStore.setText(String(n));
        }
    }
}
