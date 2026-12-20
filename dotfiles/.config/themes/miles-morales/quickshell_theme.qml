pragma Singleton
import QtQuick

QtObject {
    // ---- what the theme-engine (bar2/Colors.qml consumer) actually reads ----
    readonly property color bg:            "#0f0d13"
    readonly property color bg1:           "#16131c"
    readonly property color fg0:           "#f2edf4"
    readonly property color fg1:           "#ada5ba"
    readonly property color fg2:           "#cfc8d8"
    readonly property color fg3:           "#4d4560"
    readonly property color textPrimary:   "#f2edf4"
    readonly property color textSecondary: "#ada5ba"

    readonly property color accent:      "#e23d4b"
    readonly property color accentHover: "#2b2535"
    readonly property color border:      "#e23d4b"
    readonly property color activeWs:    "#e23d4b"
    readonly property color inactive:    "#4d4560"

    readonly property color surface:    "#16131c"
    readonly property color surfaceAlt: "#1f1b27"

    readonly property color green:   "#5ccf8f"
    readonly property color red:     "#e23d4b"
    readonly property color warning: "#f5b83d"
    readonly property color success: "#5ccf8f"
    readonly property color error:   "#ff5d6c"

    // ---- kept for anything else that reads the plain base16 names directly ----
    readonly property color background: "#0f0d13"
    readonly property color foreground: "#f2edf4"
    readonly property color cursor:     "#f2edf4"

    readonly property color color0:  "#16131c"
    readonly property color color1:  "#e23d4b"
    readonly property color color2:  "#5ccf8f"
    readonly property color color3:  "#f5b83d"
    readonly property color color4:  "#5a8dee"
    readonly property color color5:  "#c45bd6"
    readonly property color color6:  "#2bc0e4"
    readonly property color color7:  "#cfc8d8"
    readonly property color color8:  "#4d4560"
    readonly property color color9:  "#ff6b78"
    readonly property color color10: "#85dfad"
    readonly property color color11: "#f9cf75"
    readonly property color color12: "#85aaf3"
    readonly property color color13: "#d98ae4"
    readonly property color color14: "#6ad3ee"
    readonly property color color15: "#f2edf4"
}
