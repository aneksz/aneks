pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#120d1f"
    readonly property color bg1:           "#1b1430"
    readonly property color fg0:           "#f8e9f2"
    readonly property color fg1:           "#b9a7c7"
    readonly property color fg2:           "#d9c8e4"
    readonly property color fg3:           "#5b4a78"
    readonly property color textPrimary:   "#f8e9f2"
    readonly property color textSecondary: "#b9a7c7"

    readonly property color accent:      "#ff4fa3"
    readonly property color accentHover: "#352a55"
    readonly property color border:      "#ff4fa3"
    readonly property color activeWs:    "#ff4fa3"
    readonly property color inactive:    "#5b4a78"

    readonly property color surface:    "#1b1430"
    readonly property color surfaceAlt: "#241b3d"

    readonly property color green:   "#4fd6a0"
    readonly property color red:     "#ff3d5e"
    readonly property color warning: "#ffc857"
    readonly property color success: "#4fd6a0"
    readonly property color error:   "#ff3d5e"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#120d1f"
    readonly property color foreground: "#f8e9f2"
    readonly property color cursor:     "#f8e9f2"

    readonly property color color0:  "#1b1430"
    readonly property color color1:  "#ff3d5e"
    readonly property color color2:  "#4fd6a0"
    readonly property color color3:  "#ffc857"
    readonly property color color4:  "#7b6cff"
    readonly property color color5:  "#ff4fa3"
    readonly property color color6:  "#34d1e0"
    readonly property color color7:  "#d9c8e4"
    readonly property color color8:  "#5b4a78"
    readonly property color color9:  "#ff6b85"
    readonly property color color10: "#7ee8bd"
    readonly property color color11: "#ffd98a"
    readonly property color color12: "#9d93ff"
    readonly property color color13: "#ff7cbe"
    readonly property color color14: "#6fe3ee"
    readonly property color color15: "#f8e9f2"
}
