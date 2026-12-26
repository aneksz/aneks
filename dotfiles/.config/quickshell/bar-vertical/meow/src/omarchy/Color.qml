pragma Singleton
// Stand-in for Omarchy's qs.Commons Color, used by the Meowarchy cat (../src).
// Reads the same Colors.qml as the bar's ThemeEngine (written by
// apply-theme.sh), so the cat follows theme switches.
import QtQuick
import Quickshell

Singleton {
    id: root

    Loader {
        id: themeLoader
        source: "file://" + Quickshell.shellDir + "/Colors.qml"
    }
    readonly property var t: themeLoader.status === Loader.Ready ? themeLoader.item : null

    readonly property color foreground: t?.textPrimary ?? t?.fg0 ?? "#cdd6f4"
    readonly property color background: t?.bg ?? "#11111b"
    readonly property color accent: t?.accent ?? "#89b4fa"
    readonly property color warning: t?.warning ?? "#ebcb8b"
    readonly property color urgent: t?.error ?? "#f38ba8"

    // Pet card
    readonly property QtObject popups: QtObject {
        readonly property color text: root.foreground
        readonly property color background: root.background
    }
}
