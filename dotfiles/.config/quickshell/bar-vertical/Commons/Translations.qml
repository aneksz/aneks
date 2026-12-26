// Stand-in for Omarchy's qs.Commons Translations (Meowarchy cat, meow/):
// strings from <directory>/en.json; t(key) gives the key back if missing.
import QtQuick
import Quickshell.Io

Item {
    id: root
    property url directory
    property var table: ({})
    visible: false

    function t(key) {
        const s = root.table[key];
        return s === undefined ? key : s;
    }

    FileView {
        path: decodeURIComponent(root.directory.toString().replace(/^file:\/\//, "")) + "/en.json"
        onLoaded: {
            try { root.table = JSON.parse(text()); } catch (e) { console.warn("Meowarchy: bad en.json", e); }
        }
    }
}
