pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#1a2125"
    readonly property color bg1:           "#222a30"
    readonly property color fg0:           "#c9d1d9"
    readonly property color fg1:           "#8a96a3"
    readonly property color fg2:           "#c9d1d9"
    readonly property color fg3:           "#4a5568"
    readonly property color textPrimary:   "#c9d1d9"
    readonly property color textSecondary: "#8a96a3"

    readonly property color accent:      "#8fbc8f"
    readonly property color accentHover: "#3a4a55"
    readonly property color border:      "#8fbc8f"
    readonly property color activeWs:    "#8fbc8f"
    readonly property color inactive:    "#4a5568"

    readonly property color surface:    "#14191c"
    readonly property color surfaceAlt: "#2b353c"

    readonly property color green:   "#8fbc8f"
    readonly property color red:     "#e91e63"
    readonly property color warning: "#f39c12"
    readonly property color success: "#8fbc8f"
    readonly property color error:   "#e91e63"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#1a2125"
    readonly property color foreground: "#c9d1d9"
    readonly property color cursor:     "#8fbc8f"

    readonly property color color0:  "#14191c"
    readonly property color color1:  "#e91e63"
    readonly property color color2:  "#8fbc8f"
    readonly property color color3:  "#f39c12"
    readonly property color color4:  "#4ecdc4"
    readonly property color color5:  "#9b59b6"
    readonly property color color6:  "#4ecdc4"
    readonly property color color7:  "#c9d1d9"
    readonly property color color8:  "#4a5568"
    readonly property color color9:  "#c78a7a"
    readonly property color color10: "#8fbc8f"
    readonly property color color11: "#ffb74d"
    readonly property color color12: "#66d9ef"
    readonly property color color13: "#9b59b6"
    readonly property color color14: "#66d9ef"
    readonly property color color15: "#ffffff"
}
