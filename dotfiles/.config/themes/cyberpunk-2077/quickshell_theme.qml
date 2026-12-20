pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0c0e1d"
    readonly property color bg1:           "#131629"
    readonly property color fg0:           "#e6e9ff"
    readonly property color fg1:           "#9ca2c9"
    readonly property color fg2:           "#c3c8ec"
    readonly property color fg3:           "#4a4f75"
    readonly property color textPrimary:   "#e6e9ff"
    readonly property color textSecondary: "#9ca2c9"

    readonly property color accent:      "#ee5fc6"
    readonly property color accentHover: "#272c4a"
    readonly property color border:      "#ee5fc6"
    readonly property color activeWs:    "#ee5fc6"
    readonly property color inactive:    "#4a4f75"

    readonly property color surface:    "#151830"
    readonly property color surfaceAlt: "#1b1f38"

    readonly property color green:   "#3ee0a8"
    readonly property color red:     "#ff5577"
    readonly property color warning: "#ffc46b"
    readonly property color success: "#3ee0a8"
    readonly property color error:   "#ff5577"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0c0e1d"
    readonly property color foreground: "#e6e9ff"
    readonly property color cursor:     "#4fe3f0"

    readonly property color color0:  "#151830"
    readonly property color color1:  "#ff5577"
    readonly property color color2:  "#3ee0a8"
    readonly property color color3:  "#ffc46b"
    readonly property color color4:  "#6a7cff"
    readonly property color color5:  "#ee5fc6"
    readonly property color color6:  "#4fe3f0"
    readonly property color color7:  "#c3c8ec"
    readonly property color color8:  "#4a4f75"
    readonly property color color9:  "#ff8098"
    readonly property color color10: "#76ecc2"
    readonly property color color11: "#ffd699"
    readonly property color color12: "#97a3ff"
    readonly property color color13: "#f48fd8"
    readonly property color color14: "#86ecf5"
    readonly property color color15: "#e6e9ff"
}
