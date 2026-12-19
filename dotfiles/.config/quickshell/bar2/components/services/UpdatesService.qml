// components/services/UpdatesService.qml
// Pending updates: NixOS (nixos-update-list) or Arch (checkupdates), plus
// AUR and Flatpak counts, rechecked every 10 minutes. Announces new updates
// once per session with a notification; what was announced is kept in the
// session's runtime folder and shared with bar-vertical, so switching bars
// or a reload doesn't announce the same updates again.
// shell.qml re-exports these as root.archCount, root.checkAllUpdates() etc.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: updates
    visible: false

    property int archCount: 0
    property int aurCount: 0
    property int flatpakCount: 0
    property string archChecked: "—"
    property string aurChecked: "—"
    property string flatpakChecked: "—"
    property bool checking: false
    readonly property int total: archCount + aurCount + flatpakCount
    property int notifiedCount: 0
    property bool isNixOS: false

    function tsNow() {
        return Qt.formatTime(new Date(), "hh:mm:ss");
    }

    function checkAll() {
        checking = true;
        archCheck.running = true;
        aurCheck.running = true;
        flatpakCheck.running = true;
        checkingReset.restart();
    }
    function updateArch() {
        archUpdate.running = true;
    }
    function updateAur() {
        aurUpdate.running = true;
    }
    function updateFlatpak() {
        flatpakUpdate.running = true;
    }

    Component.onCompleted: checkAll()
    onTotalChanged: announceTimer.restart()

    Process {
        command: ["test", "-e", "/etc/NIXOS"]
        running: true
        onExited: code => updates.isNixOS = code === 0
    }

    Process {
        id: archCheck
        command: ["sh", "-c", "if [ -e /etc/NIXOS ]; then nixos-update-list | wc -l; else checkupdates 2>/dev/null | wc -l; fi"]
        stdout: SplitParser {
            onRead: line => {
                const n = parseInt(line.trim());
                updates.archCount = isNaN(n) ? 0 : n;
                updates.archChecked = updates.tsNow();
            }
        }
    }
    Process {
        id: aurCheck
        command: ["sh", "-c", "yay -Qua 2>/dev/null | wc -l"]
        stdout: SplitParser {
            onRead: line => {
                const n = parseInt(line.trim());
                updates.aurCount = isNaN(n) ? 0 : n;
                updates.aurChecked = updates.tsNow();
            }
        }
    }
    Process {
        id: flatpakCheck
        command: ["sh", "-c", "flatpak remote-ls --updates 2>/dev/null | wc -l"]
        stdout: SplitParser {
            onRead: line => {
                const n = parseInt(line.trim());
                updates.flatpakCount = isNaN(n) ? 0 : n;
                updates.flatpakChecked = updates.tsNow();
            }
        }
    }

    Process {
        id: archUpdate
        command: ["kitty", "-e", "pkexec", "bash", "-c", "pacman -Syu"]
        onExited: updates.checkAll()
    }
    Process {
        id: aurUpdate
        command: ["kitty", "-e", "bash", "-c", "yay -Syu --aur"]
        onExited: updates.checkAll()
    }
    Process {
        id: flatpakUpdate
        command: ["kitty", "-e", "bash", "-c", "flatpak update"]
        onExited: updates.checkAll()
    }

    Timer {
        id: checkingReset
        interval: 3000
        onTriggered: updates.checking = false
    }
    Timer {
        interval: 600000
        running: true
        repeat: true
        onTriggered: updates.checkAll()
    }

    FileView {
        id: notifiedStore
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/aneks-updates-notified"
        blockLoading: true
        printErrors: false
    }
    Timer {
        id: announceTimer
        interval: 3000
        onTriggered: {
            const n = updates.total;
            notifiedStore.reload();
            updates.notifiedCount = parseInt(notifiedStore.text()) || 0;
            if (n > 0 && updates.notifiedCount === 0)
                Quickshell.execDetached(["notify-send", "-a", "Update Center", "Updates available", n + (n === 1 ? " update is" : " updates are") + " ready to install"]);
            updates.notifiedCount = n;
            notifiedStore.setText(String(n));
        }
    }
}
