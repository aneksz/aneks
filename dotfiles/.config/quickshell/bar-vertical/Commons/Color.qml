pragma Singleton
// Stand-in for Omarchy's qs.Commons Color, used by the Meowarchy cat (meow/).
// Colours come from this bar's theme, so the cat follows apply-theme.sh.
import QtQuick
import Quickshell
import "../services" as Services

Singleton {
    id: root

    Services.ThemeEngine { id: engine }
    readonly property var theme: engine.theme

    readonly property color foreground: theme.fg
    readonly property color background: theme.bg
    readonly property color accent: theme.accent
    readonly property color warning: theme.warning
    readonly property color urgent: theme.error

    // Pet card
    readonly property QtObject popups: QtObject {
        readonly property color text: root.theme.fg
        readonly property color background: root.theme.bg
    }
}
