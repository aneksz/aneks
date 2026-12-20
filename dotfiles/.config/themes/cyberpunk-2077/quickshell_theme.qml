pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0b0c10"
    readonly property color bg1:           "#121419"
    readonly property color fg0:           "#e6eef0"
    readonly property color fg1:           "#98a3ab"
    readonly property color fg2:           "#c5ced3"
    readonly property color fg3:           "#454b57"
    readonly property color textPrimary:   "#e6eef0"
    readonly property color textSecondary: "#98a3ab"

    readonly property color accent:      "#f3e600"
    readonly property color accentHover: "#252932"
    readonly property color border:      "#f3e600"
    readonly property color activeWs:    "#f3e600"
    readonly property color inactive:    "#454b57"

    readonly property color surface:    "#14161c"
    readonly property color surfaceAlt: "#1a1d24"

    readonly property color green:   "#2fe39a"
    readonly property color red:     "#ff3b5c"
    readonly property color warning: "#ff9f1c"
    readonly property color success: "#2fe39a"
    readonly property color error:   "#ff3b5c"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0b0c10"
    readonly property color foreground: "#e6eef0"
    readonly property color cursor:     "#f3e600"

    readonly property color color0:  "#14161c"
    readonly property color color1:  "#ff3b5c"
    readonly property color color2:  "#2fe39a"
    readonly property color color3:  "#f3e600"
    readonly property color color4:  "#3d8bff"
    readonly property color color5:  "#e040c8"
    readonly property color color6:  "#19e3e8"
    readonly property color color7:  "#c5ced3"
    readonly property color color8:  "#454b57"
    readonly property color color9:  "#ff6e86"
    readonly property color color10: "#6aefb9"
    readonly property color color11: "#f8ef5c"
    readonly property color color12: "#76abff"
    readonly property color color13: "#ea75d8"
    readonly property color color14: "#62edf0"
    readonly property color color15: "#e6eef0"
}
