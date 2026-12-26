pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0d100c"
    readonly property color bg1:           "#151a13"
    readonly property color fg0:           "#e4e0cc"
    readonly property color fg1:           "#a0a58f"
    readonly property color fg2:           "#c9c6b3"
    readonly property color fg3:           "#4a5444"
    readonly property color textPrimary:   "#e4e0cc"
    readonly property color textSecondary: "#a0a58f"

    readonly property color accent:      "#86b83f"
    readonly property color accentHover: "#2b3427"
    readonly property color border:      "#86b83f"
    readonly property color activeWs:    "#86b83f"
    readonly property color inactive:    "#4a5444"

    readonly property color surface:    "#151a13"
    readonly property color surfaceAlt: "#1e251b"

    readonly property color green:   "#86b83f"
    readonly property color red:     "#d1343a"
    readonly property color warning: "#e0782a"
    readonly property color success: "#86b83f"
    readonly property color error:   "#d1343a"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0d100c"
    readonly property color foreground: "#e4e0cc"
    readonly property color cursor:     "#86b83f"

    readonly property color color0:  "#151a13"
    readonly property color color1:  "#d1343a"
    readonly property color color2:  "#86b83f"
    readonly property color color3:  "#d8b44a"
    readonly property color color4:  "#5b7fe0"
    readonly property color color5:  "#b45fd0"
    readonly property color color6:  "#4fb0b8"
    readonly property color color7:  "#c9c6b3"
    readonly property color color8:  "#4a5444"
    readonly property color color9:  "#e2585c"
    readonly property color color10: "#a2cf63"
    readonly property color color11: "#e6c96f"
    readonly property color color12: "#829ff0"
    readonly property color color13: "#c985de"
    readonly property color color14: "#78c9cf"
    readonly property color color15: "#f1eedd"
}
