// services/Reminders.qml
// Calendar reminders: every 30 s scripts/events.py sends any that are due
// as notifications (so they show as toasts and in the notification list):
// 10 minutes before a timed event, again when it starts, and 9:00 for
// all-day ones. It remembers what it sent, so a bar restart doesn't repeat them.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    Process {
        id: remind
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py", "remind"]
    }
    Timer {
        interval: 30000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: if (!remind.running) remind.running = true
    }
}
