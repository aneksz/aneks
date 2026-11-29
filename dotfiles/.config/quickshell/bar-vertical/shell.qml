//@ pragma UseQApplication
// Vertical bar (run with: qs -c bar-vertical)
//
// Layout lives in Bar.qml, data in services/, bar pieces in modules/.
// Colours come from bar2's ThemeEngine, so both bars follow apply-theme.sh.
// The toast, volume/caps OSDs and launcher are the existing windows from
// components/ and windows/, restyled in a later pass.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "services" as Services
import "components"
import "windows"
import "../bar2/components" as Shared

ShellRoot {
    id: root

    Shared.ThemeEngine { id: themeEngine }
    readonly property var theme: themeEngine.theme

    Services.Stats { id: stats }
    Services.Network { id: network }
    Services.Media { id: media }

    Bar {
        theme: root.theme
        stats: stats
        network: network
        media: media
    }

    // ── Notifications → toast ───────────────────────────────────
    property var currentNotif: null
    property bool doNotDisturb: false

    NotificationServer {
        keepOnReload: true
        imageSupported: true
        actionsSupported: true
        onNotification: n => {
            n.tracked = true;
            // Notifications restored after a reload were already shown
            if (!n.lastGeneration)
                root.currentNotif = n;
        }
    }

    Toast {
        theme: root.theme
        currentNotif: root.currentNotif
        doNotDisturb: root.doNotDisturb
        onDismiss: root.currentNotif = null
    }

    VolumeOSD { theme: root.theme }
    CapsLockOSD { theme: root.theme }
    Launcher { theme: root.theme }
}
