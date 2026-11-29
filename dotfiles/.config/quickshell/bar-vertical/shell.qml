//@ pragma UseQApplication
// Vertical bar (run with: qs -c bar-vertical)
//
// Layout lives in Bar.qml, data in services/, bar pieces in modules/.
// Colours come from bar2's ThemeEngine, so both bars follow apply-theme.sh.
// Toasts live in windows/Toasts.qml (daemon in services/Notifications.qml).
// The volume/caps OSDs and launcher are still the older windows, restyled next.
import QtQuick
import Quickshell
import "services" as Services
import "components"
import "windows"

ShellRoot {
    id: root

    Services.ThemeEngine { id: themeEngine }
    readonly property var theme: themeEngine.theme

    Services.Stats { id: stats }
    Services.Network { id: network }
    Services.Media { id: media }
    Services.Weather { id: weather }
    Services.Toggles { id: toggles }
    Services.Repo { id: repo }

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
        repo: repo
        barRect: bar.background
    }

    // ── Notifications → toasts ──────────────────────────────────
    Services.Notifications { id: notifications }

    Toasts {
        theme: root.theme
        service: notifications
    }

    VolumeOSD { theme: root.theme }
    CapsLockOSD { theme: root.theme }
    Launcher { theme: root.theme }
}
