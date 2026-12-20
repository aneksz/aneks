pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#121512"
    readonly property color bg1:           "#181c18"
    readonly property color fg0:           "#e4dfcf"
    readonly property color fg1:           "#a7a593"
    readonly property color fg2:           "#c9c4b3"
    readonly property color fg3:           "#55604f"
    readonly property color textPrimary:   "#e4dfcf"
    readonly property color textSecondary: "#a7a593"

    readonly property color accent:      "#c8714f"
    readonly property color accentHover: "#2c342a"
    readonly property color border:      "#c8714f"
    readonly property color activeWs:    "#c8714f"
    readonly property color inactive:    "#55604f"

    readonly property color surface:    "#181c18"
    readonly property color surfaceAlt: "#20261f"

    readonly property color green:   "#8fa36a"
    readonly property color red:     "#c45b4f"
    readonly property color warning: "#d6a35c"
    readonly property color success: "#8fa36a"
    readonly property color error:   "#c45b4f"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#121512"
    readonly property color foreground: "#e4dfcf"
    readonly property color cursor:     "#e4dfcf"

    readonly property color color0:  "#181c18"
    readonly property color color1:  "#c45b4f"
    readonly property color color2:  "#8fa36a"
    readonly property color color3:  "#d6a35c"
    readonly property color color4:  "#6f8fa6"
    readonly property color color5:  "#a77b8f"
    readonly property color color6:  "#6f9a94"
    readonly property color color7:  "#c9c4b3"
    readonly property color color8:  "#55604f"
    readonly property color color9:  "#d9776b"
    readonly property color color10: "#a9bd86"
    readonly property color color11: "#e3bd80"
    readonly property color color12: "#8eabc0"
    readonly property color color13: "#c098ab"
    readonly property color color14: "#8fb8b2"
    readonly property color color15: "#e4dfcf"
}
