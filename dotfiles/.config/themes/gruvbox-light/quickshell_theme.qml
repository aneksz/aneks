pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#fbf1c7"
    readonly property color bg1:           "#ece3bb"
    readonly property color fg0:           "#3c3836"
    readonly property color fg1:           "#5b564d"
    readonly property color fg2:           "#5b564d"
    readonly property color fg3:           "#8c8673"
    readonly property color textPrimary:   "#3c3836"
    readonly property color textSecondary: "#5b564d"

    readonly property color accent:      "#076678"
    readonly property color accentHover: "#d5cba4"
    readonly property color border:      "#076678"
    readonly property color activeWs:    "#076678"
    readonly property color inactive:    "#8c8673"

    readonly property color surface:    "#ebdab2"
    readonly property color surfaceAlt: "#e2d8b0"

    readonly property color green:   "#79740e"
    readonly property color red:     "#9d0006"
    readonly property color warning: "#b57614"
    readonly property color success: "#79740e"
    readonly property color error:   "#9d0006"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#fbf1c7"
    readonly property color foreground: "#3c3836"
    readonly property color cursor:     "#3c3836"

    readonly property color color0:  "#ebdab2"
    readonly property color color1:  "#9d0006"
    readonly property color color2:  "#79740e"
    readonly property color color3:  "#b57614"
    readonly property color color4:  "#076678"
    readonly property color color5:  "#8f3f71"
    readonly property color color6:  "#427b58"
    readonly property color color7:  "#5b564d"
    readonly property color color8:  "#8c8673"
    readonly property color color9:  "#8b0b0f"
    readonly property color color10: "#6d6916"
    readonly property color color11: "#9e6a1a"
    readonly property color color12: "#115d6b"
    readonly property color color13: "#7f3e66"
    readonly property color color14: "#416e52"
    readonly property color color15: "#2c2927"
}
