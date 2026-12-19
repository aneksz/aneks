// components/Ipc.qml
// Keybind entry points (qs ipc call <target> <function>) for the Island bar.
// `shell` is shell.qml's root; `launcherPanel` and `timer` are the
// launcher panel and the TimerService.
import QtQuick
import Quickshell.Io

Item {
    id: ipc
    visible: false

    required property var shell
    property var launcherPanel
    property var timer

    IpcHandler {
        target: "launcher"
        function toggle() {
            ipc.shell.launcherVisible = !ipc.shell.launcherVisible;
            if (ipc.shell.launcherVisible && ipc.launcherPanel)
                ipc.launcherPanel.openLauncher();
        }
    }

    IpcHandler {
        target: "timer"
        function open() {
            ipc.shell.timerOsdVisible = true;
        }
        function toggle() {
            ipc.shell.timerOsdVisible ? ipc.shell.closeTimerPanel() : (ipc.shell.timerOsdVisible = true);
        }
        // qs ipc call timer start 25   -> 25 minute timer
        function start(minutes: int) {
            ipc.timer.start(minutes * 60);
        }
        function pause() {
            ipc.timer.toggle();
        }
        function cancel() {
            ipc.timer.cancel();
        }
    }

    // Bluetooth panel: opened from the hub's Bluetooth button (or a keybind);
    // the hub closes itself when another panel opens
    IpcHandler {
        target: "bluetooth"
        function open() {
            ipc.shell.bluetoothVisible = true;
        }
        function toggle() {
            ipc.shell.bluetoothVisible = !ipc.shell.bluetoothVisible;
        }
    }

    // Power menu (SUPER+P): closes everything else first, so it gets the
    // whole island
    IpcHandler {
        target: "power"
        function toggle() {
            const s = ipc.shell;
            if (s.powerVisible) {
                s.powerVisible = false;
                return;
            }
            s.closeAllPanels();
            s.powerVisible = true;
        }
    }
}
