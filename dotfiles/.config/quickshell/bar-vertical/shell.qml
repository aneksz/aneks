//@ pragma UseQApplication
// Vertical bar (run with: qs -p ~/.config/quickshell/bar-vertical)
// BAR_EDGE=top runs it along the top of the screen instead; bar-switch.sh
// takes care of that.
//
// Layout lives in Bar.qml, data in services/, bar pieces in modules/.
// Colours come from bar2's ThemeEngine, so both bars follow apply-theme.sh.
// Toasts grow out of the bar (ToastMorph.qml; daemon in services/Notifications.qml).
// Volume and Caps Lock pop-ups, the launcher and every panel are cards (CardMorph).
import QtQuick
import Quickshell
import "services" as Services
import "windows"

ShellRoot {
    id: root

    Services.ThemeEngine { id: themeEngine }
    readonly property var theme: themeEngine.theme
    readonly property string edge: ["top", "right", "bottom"].includes(Quickshell.env("BAR_EDGE")) ? Quickshell.env("BAR_EDGE") : "left"

    Services.Stats { id: stats }
    Services.Network { id: network }
    Services.Media { id: media }
    Services.Weather { id: weather }
    Services.Toggles { id: toggles }
    Services.BarSettings { id: barSettings }      // control centre → Bar tab
    Services.Repo { id: repo }
    Services.TimerService { id: timerService }   // bar2's countdown (SUPER+T)
    Services.Capture { id: capture }             // screenshots + screen recording
    Services.BluetoothAudio {}                   // audio for reconnecting headphones
    Services.Peripherals { id: peripherals }     // mouse + keyboard battery (Solaar)
    Services.Reminders {}                        // calendar events → notifications

    Bar {
        id: bar
        morph: cardWindow.morph
        repo: repo
        theme: root.theme
        stats: stats
        network: network
        media: media
        weather: weather
        notifications: notifications
        toggles: toggles
        timer: timerService
        capture: capture
        settings: barSettings
        peripherals: peripherals
        edge: root.edge
    }

    // Cards and the control centre grow out of the bar in this window
    CardWindow {
        id: cardWindow
        theme: root.theme
        stats: stats
        network: network
        media: media
        weather: weather
        notifications: notifications
        toggles: toggles
        barSettings: barSettings
        repo: repo
        timer: timerService
        capture: capture
        edge: root.edge
        barRect: bar.background
        docking: bar.docking
        dockTarget: bar.dockTarget
        onDockMoved: (x, y) => bar.dockHover(x, y)
        onDockDropped: bar.dockDrop()
        onDockCancelled: bar.dockCancel()
        barGap: bar.gap
        barThickness: bar.barWidth
    }

    // ── Notifications → toasts ──────────────────────────────────
    Services.Notifications {
        id: notifications
        dnd: toggles.dnd                 // saved with the other toggles
        onDndChanged: if (toggles.ready) toggles.dnd = dnd
    }


}
