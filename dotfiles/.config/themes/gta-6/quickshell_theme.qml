pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#151d2c"
    readonly property color bg1:           "#1b2537"
    readonly property color fg0:           "#e6e4f2"
    readonly property color fg1:           "#9993c3"
    readonly property color fg2:           "#c9c7de"
    readonly property color fg3:           "#6f70a2"
    readonly property color textPrimary:   "#e6e4f2"
    readonly property color textSecondary: "#9993c3"

    readonly property color accent:      "#eb9998"
    readonly property color accentHover: "#2b3f5a"
    readonly property color border:      "#eb9998"
    readonly property color activeWs:    "#eb9998"
    readonly property color inactive:    "#6f70a2"

    readonly property color surface:    "#1b2537"
    readonly property color surfaceAlt: "#223047"

    readonly property color green:   "#8fcfaa"
    readonly property color red:     "#e0727f"
    readonly property color warning: "#e8c08a"
    readonly property color success: "#8fcfaa"
    readonly property color error:   "#e0727f"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#151d2c"
    readonly property color foreground: "#e6e4f2"
    readonly property color cursor:     "#e6e4f2"

    readonly property color color0:  "#1b2537"
    readonly property color color1:  "#e0727f"
    readonly property color color2:  "#8fcfaa"
    readonly property color color3:  "#e8c08a"
    readonly property color color4:  "#7679b5"
    readonly property color color5:  "#a373d3"
    readonly property color color6:  "#7ab3c9"
    readonly property color color7:  "#c9c7de"
    readonly property color color8:  "#6f70a2"
    readonly property color color9:  "#eb9998"
    readonly property color color10: "#c1e1cd"
    readonly property color color11: "#f2d3a6"
    readonly property color color12: "#9993c3"
    readonly property color color13: "#c29be6"
    readonly property color color14: "#a3cfe0"
    readonly property color color15: "#eceaf6"
}
