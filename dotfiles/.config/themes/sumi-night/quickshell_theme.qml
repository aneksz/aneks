pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#16171b"
    readonly property color bg1:           "#202126"
    readonly property color fg0:           "#e6dfd0"
    readonly property color fg1:           "#9a958b"
    readonly property color fg2:           "#e6dfd0"
    readonly property color fg3:           "#6a6762"
    readonly property color textPrimary:   "#e6dfd0"
    readonly property color textSecondary: "#9a958b"

    readonly property color accent:      "#d4523b"
    readonly property color accentHover: "#35353b"
    readonly property color border:      "#d4523b"
    readonly property color activeWs:    "#d4523b"
    readonly property color inactive:    "#6a6762"

    readonly property color surface:    "#202126"
    readonly property color surfaceAlt: "#28292f"

    readonly property color green:   "#a3ab8c"
    readonly property color red:     "#d4523b"
    readonly property color warning: "#c98f6a"
    readonly property color success: "#a3ab8c"
    readonly property color error:   "#db705c"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#16171b"
    readonly property color foreground: "#e6dfd0"
    readonly property color cursor:     "#e6dfd0"

    readonly property color color0:  "#202126"
    readonly property color color1:  "#d4523b"
    readonly property color color2:  "#a3ab8c"
    readonly property color color3:  "#cbb48a"
    readonly property color color4:  "#929fb0"
    readonly property color color5:  "#b394a3"
    readonly property color color6:  "#95aba7"
    readonly property color color7:  "#e6dfd0"
    readonly property color color8:  "#6a6762"
    readonly property color color9:  "#db705c"
    readonly property color color10: "#b6bca4"
    readonly property color color11: "#d8c6a6"
    readonly property color color12: "#aab4c1"
    readonly property color color13: "#c4acb8"
    readonly property color color14: "#acbdba"
    readonly property color color15: "#f7f2e6"
}
