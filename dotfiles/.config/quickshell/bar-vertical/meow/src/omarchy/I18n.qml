pragma Singleton
// Stand-in for Omarchy's qs.Commons I18n (Meowarchy cat, meow/)
import QtQuick
import Quickshell

Singleton {
    function formatNumber(n) {
        return Number(n).toLocaleString(Qt.locale(), "f", 0);
    }
}
