// Stand-in for Omarchy's qs.Ui BarWidget, the base of the Meowarchy cat
// (meow/src/PetWidget.qml). The host bar sets `vertical` and `barSize`.
import QtQuick
import "." as Commons

Item {
    id: root
    property string moduleName
    property bool vertical: false
    property real barSize: 42           // bar thickness
    property bool underFullscreen: false
    property var morph                  // the bar's CardMorph: the pet card grows out of it
    // what the cat reads off the bar: the colour she's drawn in by default
    property QtObject bar: QtObject {
        readonly property color barForeground: Commons.Color.foreground
    }

    // Omarchy's per-widget bar settings; here everything comes from
    // ~/.config/meowarchy/settings.json, so always the fallback
    function setting(name, fallback) {
        return fallback;
    }
}
