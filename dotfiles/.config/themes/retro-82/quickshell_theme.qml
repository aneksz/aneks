pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#00172e"
    readonly property color bg1:           "#0a2539"
    readonly property color fg0:           "#f6dcac"
    readonly property color fg1:           "#a29981"
    readonly property color fg2:           "#f6dcac"
    readonly property color fg3:           "#57898a"
    readonly property color textPrimary:   "#f6dcac"
    readonly property color textSecondary: "#a29981"

    readonly property color accent:      "#faa968"
    readonly property color accentHover: "#1c3b4b"
    readonly property color border:      "#faa968"
    readonly property color activeWs:    "#faa968"
    readonly property color inactive:    "#57898a"

    readonly property color surface:    "#00172e"
    readonly property color surfaceAlt: "#133042"

    readonly property color green:   "#028391"
    readonly property color red:     "#f85525"
    readonly property color warning: "#e97b3c"
    readonly property color success: "#028391"
    readonly property color error:   "#f85525"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#00172e"
    readonly property color foreground: "#f6dcac"
    readonly property color cursor:     "#f6dcac"

    readonly property color color0:  "#00172e"
    readonly property color color1:  "#f85525"
    readonly property color color2:  "#028391"
    readonly property color color3:  "#e97b3c"
    readonly property color color4:  "#faa968"
    readonly property color color5:  "#3f8f8a"
    readonly property color color6:  "#8cbfb8"
    readonly property color color7:  "#f6dcac"
    readonly property color color8:  "#57898a"
    readonly property color color9:  "#f97751"
    readonly property color color10: "#35a2a7"
    readonly property color color11: "#ed9563"
    readonly property color color12: "#fbb986"
    readonly property color color13: "#65a5a1"
    readonly property color color14: "#a3ccc6"
    readonly property color color15: "#f6dcac"
}
