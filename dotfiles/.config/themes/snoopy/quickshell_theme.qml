pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#fbf8f1"
    readonly property color bg1:           "#f2eee4"
    readonly property color fg0:           "#2b2a2e"
    readonly property color fg1:           "#66636e"
    readonly property color fg2:           "#6b6873"
    readonly property color fg3:           "#a39f98"
    readonly property color textPrimary:   "#2b2a2e"
    readonly property color textSecondary: "#66636e"

    readonly property color accent:      "#2e7f7d"
    readonly property color accentHover: "#dad4c4"
    readonly property color border:      "#2e7f7d"
    readonly property color activeWs:    "#2e7f7d"
    readonly property color inactive:    "#a39f98"

    readonly property color surface:    "#e9e4d8"
    readonly property color surfaceAlt: "#e8e3d6"

    readonly property color green:   "#4f8a3c"
    readonly property color red:     "#c8402c"
    readonly property color warning: "#c98a14"
    readonly property color success: "#4f8a3c"
    readonly property color error:   "#c8402c"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#fbf8f1"
    readonly property color foreground: "#2b2a2e"
    readonly property color cursor:     "#2b2a2e"

    readonly property color color0:  "#e9e4d8"
    readonly property color color1:  "#c8402c"
    readonly property color color2:  "#4f8a3c"
    readonly property color color3:  "#c98a14"
    readonly property color color4:  "#2a7fa8"
    readonly property color color5:  "#9a5aa8"
    readonly property color color6:  "#2f8a88"
    readonly property color color7:  "#6b6873"
    readonly property color color8:  "#a39f98"
    readonly property color color9:  "#e05a44"
    readonly property color color10: "#63a04e"
    readonly property color color11: "#e0a52a"
    readonly property color color12: "#3d95c0"
    readonly property color color13: "#ad6fbb"
    readonly property color color14: "#2e7f7d"
    readonly property color color15: "#2b2a2e"
}
