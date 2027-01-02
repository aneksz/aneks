// services/Reminders.qml
// Calendar reminders: scripts/events.py sends any that are due as
// notifications (so they show as toasts and in the notification list):
// 10 minutes before a timed event, again when it starts, and 9:00 for
// all-day ones. It remembers what it sent, so a bar restart doesn't repeat them.
//
// The check runs just after each minute turns over (events start on the
// minute), so a reminder shows within about a second of the clock changing.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    Process {
        id: remind
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py", "remind"]
    }
    function check() { if (!remind.running) remind.running = true; }
    Timer {
        id: tick
        repeat: false
        running: true
        interval: 1000
        onTriggered: {
            parent.check();
            // next: 300 ms into the coming minute (re-aimed each time, so
            // sleep/resume or drift can't push it off)
            const now = new Date();
            interval = 60000 - (now.getSeconds() * 1000 + now.getMilliseconds()) + 300;
            restart();
        }
    }
}
