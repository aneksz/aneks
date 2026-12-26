pragma Singleton
// Stand-in for Omarchy's qs.Commons Style (Meowarchy cat, meow/).
// `scale` sizes the cat for this bar, which is thicker than Omarchy's.
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property real scale: 1.35

    function space(n) {
        return n * scale;
    }
    // Animations on; a 0 here would freeze the cat
    function duration(ms) {
        return ms;
    }

    readonly property QtObject font: QtObject {
        readonly property string family: "SF Compact Rounded"
        readonly property real caption: 12
        readonly property real subtitle: 15
    }
}
