pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0d1019"
    readonly property color bg1:           "#141a26"
    readonly property color fg0:           "#eef1f7"
    readonly property color fg1:           "#a3aec4"
    readonly property color fg2:           "#c9d0de"
    readonly property color fg3:           "#4a5670"
    readonly property color textPrimary:   "#eef1f7"
    readonly property color textSecondary: "#a3aec4"

    readonly property color accent:      "#e5383b"
    readonly property color accentHover: "#27324a"
    readonly property color border:      "#e5383b"
    readonly property color activeWs:    "#e5383b"
    readonly property color inactive:    "#4a5670"

    readonly property color surface:    "#141a26"
    readonly property color surfaceAlt: "#1c2433"

    readonly property color green:   "#4fc28a"
    readonly property color red:     "#e5383b"
    readonly property color warning: "#f2b44a"
    readonly property color success: "#4fc28a"
    readonly property color error:   "#ff6b6b"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0d1019"
    readonly property color foreground: "#eef1f7"
    readonly property color cursor:     "#eef1f7"

    readonly property color color0:  "#141a26"
    readonly property color color1:  "#e5383b"
    readonly property color color2:  "#4fc28a"
    readonly property color color3:  "#f2b44a"
    readonly property color color4:  "#4f8fe6"
    readonly property color color5:  "#b56ce0"
    readonly property color color6:  "#4fc1d6"
    readonly property color color7:  "#c9d0de"
    readonly property color color8:  "#4a5670"
    readonly property color color9:  "#ff6b6b"
    readonly property color color10: "#7ad8a8"
    readonly property color color11: "#f7cd7f"
    readonly property color color12: "#7aa7ef"
    readonly property color color13: "#cd96ec"
    readonly property color color14: "#7ad3e3"
    readonly property color color15: "#eef1f7"
}
