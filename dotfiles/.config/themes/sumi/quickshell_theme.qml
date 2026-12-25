pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#030706"
    readonly property color bg1:           "#0e1514"
    readonly property color fg0:           "#d5dad9"
    readonly property color fg1:           "#8e9e9a"
    readonly property color fg2:           "#d5dad9"
    readonly property color fg3:           "#7f908c"
    readonly property color textPrimary:   "#d5dad9"
    readonly property color textSecondary: "#8e9e9a"

    readonly property color accent:      "#c4d0d3"
    readonly property color accentHover: "#2b3030"
    readonly property color border:      "#c4d0d3"
    readonly property color activeWs:    "#c4d0d3"
    readonly property color inactive:    "#7f908c"

    readonly property color surface:    "#030706"
    readonly property color surfaceAlt: "#182120"

    readonly property color green:   "#a1cebc"
    readonly property color red:     "#fef9ea"
    readonly property color warning: "#c7bdad"
    readonly property color success: "#a1cebc"
    readonly property color error:   "#d98e80"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#030706"
    readonly property color foreground: "#d5dad9"
    readonly property color cursor:     "#c4d0d3"

    readonly property color color0:  "#030706"
    readonly property color color1:  "#fef9ea"
    readonly property color color2:  "#a1cebc"
    readonly property color color3:  "#697d94"
    readonly property color color4:  "#9fb4c6"
    readonly property color color5:  "#b5c8bd"
    readonly property color color6:  "#89c2bd"
    readonly property color color7:  "#d5dad9"
    readonly property color color8:  "#7f908c"
    readonly property color color9:  "#fffcf5"
    readonly property color color10: "#b6e3d1"
    readonly property color color11: "#7c90a8"
    readonly property color color12: "#b3c9db"
    readonly property color color13: "#caddd2"
    readonly property color color14: "#9dd7d2"
    readonly property color color15: "#eef1f0"
}
