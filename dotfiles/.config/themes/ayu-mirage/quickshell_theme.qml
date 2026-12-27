pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#1f2430"
    readonly property color bg1:           "#262c39"
    readonly property color fg0:           "#cccac2"
    readonly property color fg1:           "#9ba2ac"
    readonly property color fg2:           "#c7c7c7"
    readonly property color fg3:           "#686868"
    readonly property color textPrimary:   "#cccac2"
    readonly property color textSecondary: "#9ba2ac"

    readonly property color accent:      "#ffcc66"
    readonly property color accentHover: "#3d4558"
    readonly property color border:      "#ffcc66"
    readonly property color activeWs:    "#ffcc66"
    readonly property color inactive:    "#686868"

    readonly property color surface:    "#171b24"
    readonly property color surfaceAlt: "#2f3646"

    readonly property color green:   "#87d96c"
    readonly property color red:     "#ed8274"
    readonly property color warning: "#ffad66"
    readonly property color success: "#87d96c"
    readonly property color error:   "#f28779"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#1f2430"
    readonly property color foreground: "#cccac2"
    readonly property color cursor:     "#ffcc66"

    readonly property color color0:  "#171b24"
    readonly property color color1:  "#ed8274"
    readonly property color color2:  "#87d96c"
    readonly property color color3:  "#facc6e"
    readonly property color color4:  "#6dcbfa"
    readonly property color color5:  "#dabafa"
    readonly property color color6:  "#90e1c6"
    readonly property color color7:  "#c7c7c7"
    readonly property color color8:  "#686868"
    readonly property color color9:  "#f28779"
    readonly property color color10: "#d5ff80"
    readonly property color color11: "#ffd173"
    readonly property color color12: "#73d0ff"
    readonly property color color13: "#dfbfff"
    readonly property color color14: "#95e6cb"
    readonly property color color15: "#ffffff"
}
