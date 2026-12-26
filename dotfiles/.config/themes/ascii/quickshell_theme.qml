pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0d0d0c"
    readonly property color bg1:           "#171716"
    readonly property color fg0:           "#cfccc4"
    readonly property color fg1:           "#8f8c85"
    readonly property color fg2:           "#cfccc4"
    readonly property color fg3:           "#6f6c66"
    readonly property color textPrimary:   "#cfccc4"
    readonly property color textSecondary: "#8f8c85"

    readonly property color accent:      "#f0a640"
    readonly property color accentHover: "#2b2a27"
    readonly property color border:      "#f0a640"
    readonly property color activeWs:    "#f0a640"
    readonly property color inactive:    "#6f6c66"

    readonly property color surface:    "#171716"
    readonly property color surfaceAlt: "#201f1d"

    readonly property color green:   "#a3b07e"
    readonly property color red:     "#d0786a"
    readonly property color warning: "#cf885c"
    readonly property color success: "#a3b07e"
    readonly property color error:   "#d0786a"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0d0d0c"
    readonly property color foreground: "#cfccc4"
    readonly property color cursor:     "#f0a640"

    readonly property color color0:  "#171716"
    readonly property color color1:  "#d0786a"
    readonly property color color2:  "#a3b07e"
    readonly property color color3:  "#dea966"
    readonly property color color4:  "#8ea3b8"
    readonly property color color5:  "#b493a6"
    readonly property color color6:  "#8fb3a8"
    readonly property color color7:  "#cfccc4"
    readonly property color color8:  "#6f6c66"
    readonly property color color9:  "#e89585"
    readonly property color color10: "#bfcb99"
    readonly property color color11: "#ebc487"
    readonly property color color12: "#aabdd0"
    readonly property color color13: "#cdb0c1"
    readonly property color color14: "#aacdc2"
    readonly property color color15: "#f4f1e8"
}
