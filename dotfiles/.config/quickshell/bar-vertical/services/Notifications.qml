// services/Notifications.qml
// The notification daemon. Keeps every notification for the history (the
// control centre reads `history`) and a short list of `popups` for toasts.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Item {
    id: root
    visible: false

    property bool dnd: false
    property int maxPopups: 3

    // When each notification arrived (ms), by id, for "5m ago"
    property var times: ({})

    // Toasts on screen, newest first
    property var popups: []

    // Spotify's song-change notifications grow out of the bar's media section
    // as a now-playing card (Bar.qml) instead of becoming a toast at the top
    property bool songsAtMedia: true
    signal songChanged()
    // Everything not yet cleared, newest first (song changes left out)
    readonly property var history: Array.from(server.trackedNotifications.values).filter(n => !isTransient(n)).reverse()

    // Spotify's "now playing" pop-ups: shown as a toast, never kept
    function isTransient(n) {
        return String(n.appName || n.desktopEntry || "").toLowerCase().includes("spotify");
    }

    function removePopup(n) {
        if (!popups.includes(n))
            return;                      // already gone (expire() below closes it, which calls this again)
        popups = popups.filter(p => p !== n);
        if (isTransient(n))
            n.expire();
    }

    // Clicking a toast: run its default action (if any) and close it
    function activate(n) {
        const def = Array.from(n.actions || []).find(a => a.identifier === "default");
        if (def)
            def.invoke();
        n.dismiss();
    }

    function clearAll() {
        for (const n of Array.from(server.trackedNotifications.values))
            n.dismiss();
    }

    NotificationServer {
        id: server
        keepOnReload: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            if (!root.times[n.id])
                root.times[n.id] = Date.now();
            n.closed.connect(() => root.removePopup(n));
            // Notifications restored after a reload were already shown
            if (n.lastGeneration || root.dnd) {
                if (root.isTransient(n))
                    n.expire();
                return;
            }
            if (root.songsAtMedia && root.isTransient(n)) {
                root.songChanged();
                n.expire();
                return;
            }
            root.popups = [n].concat(root.popups).slice(0, root.maxPopups);
        }
    }

    // ── How each notification looks ─────────────────────────────
    // Built-in ones (theme engine, update center, timer...) get a Material
    // Symbols glyph in the accent colour, the same set bar2's toast knows.
    function glyphFor(n) {
        const app = String(n.appName || n.desktopEntry || "").toLowerCase();
        const summary = String(n.summary || "").toLowerCase();
        const body = String(n.body || "").toLowerCase();
        const on = body.includes("on");
        if (summary.includes("theme updated") || body.includes("theme updated")) return "palette";
        if (app === "timer") return "timer";
        if (app === "bar") return body.includes("vertical") ? "dock_to_right" : body.includes("top bar") ? "toolbar" : "top_panel_open";   // bar-switch.sh
        if (app.includes("update center") || summary.includes("update center")) return "system_update";
        if (app.includes("qbittorrent")) return "download";
        if (summary.includes("stay awake")) return on ? "coffee" : "coffee_maker";
        if (summary.includes("night light")) return on ? "nightlight" : "light_mode";
        if (app.includes("betterbird") || app.includes("thunderbird")) return "mail";
        return "";
    }

    // Picture for the toast: album art / sender image first, then the app's icon
    function imageFor(n) {
        let img = n.image || "";
        if (img.startsWith("image://icon/http"))
            img = img.replace("image://icon/", "");
        if (img.startsWith("/"))
            img = "file://" + img;
        if (img !== "")
            return img;
        const icon = n.appIcon || "";
        if (icon.startsWith("/"))
            return "file://" + icon;
        return icon !== "" ? Quickshell.iconPath(icon, true) : "";
    }
}
