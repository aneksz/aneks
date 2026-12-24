pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0d110e"
    readonly property color bg1:           "#131d16"
    readonly property color fg0:           "#a8bc9e"
    readonly property color fg1:           "#6e876c"
    readonly property color fg2:           "#a8bc9e"
    readonly property color fg3:           "#435c46"
    readonly property color textPrimary:   "#a8bc9e"
    readonly property color textSecondary: "#6e876c"

    readonly property color accent:      "#8fb874"
    readonly property color accentHover: "#2b4031"
    readonly property color border:      "#8fb874"
    readonly property color activeWs:    "#8fb874"
    readonly property color inactive:    "#435c46"

    readonly property color surface:    "#131d16"
    readonly property color surfaceAlt: "#1b3022"

    readonly property color green:   "#8fb874"
    readonly property color red:     "#a83e36"
    readonly property color warning: "#b58e4c"
    readonly property color success: "#8fb874"
    readonly property color error:   "#c95348"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0d110e"
    readonly property color foreground: "#a8bc9e"
    readonly property color cursor:     "#8fb874"

    readonly property color color0:  "#131d16"
    readonly property color color1:  "#a83e36"
    readonly property color color2:  "#8fb874"
    readonly property color color3:  "#b58e4c"
    readonly property color color4:  "#6e876c"
    readonly property color color5:  "#c46a3a"
    readonly property color color6:  "#6e9e68"
    readonly property color color7:  "#a8bc9e"
    readonly property color color8:  "#435c46"
    readonly property color color9:  "#c95348"
    readonly property color color10: "#a4cc88"
    readonly property color color11: "#cca55e"
    readonly property color color12: "#88a484"
    readonly property color color13: "#d67f4e"
    readonly property color color14: "#85b37e"
    readonly property color color15: "#b8caa8"
}
