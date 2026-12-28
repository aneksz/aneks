// services/Notifications.qml
// The notification daemon. Keeps every notification in a history saved to
// disk (the control centre reads `history`) and a short list of `popups`
// for toasts.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Item {
    id: root
    visible: false

    property bool dnd: false
    property int maxPopups: 3

    // ── History, kept on disk (like bar2's NotificationHistory) ─────
    // Every notification is saved with its arrival time and stays until you
    // dismiss it, so the list survives a reload (changing theme), a restart
    // or switching bars. While the bar runs, an entry is linked to its live
    // notification so clicking it still runs the app's action.
    readonly property int maxHistory: 200

    FileView {
        id: store
        path: Quickshell.statePath("notification_history.json")
        blockLoading: true
        printErrors: false               // no file yet on the first run
        onAdapterUpdated: writeAdapter()
        onLoadFailed: {}
        JsonAdapter {
            id: saved
            property var entries: []     // { key, id, summary, body, appName, appIcon, image, time }, oldest first
        }
    }

    // Live notification id -> its history entry. Survives a reload (the
    // notifications do too), but not a restart: then ids start again and the
    // old entries are plain history.
    PersistentProperties {
        id: session
        reloadableId: "barVerticalNotificationKeys"
        property var keys: ({})
    }

    function record(n) {
        const key = Date.now() + "-" + n.id;
        const k = Object.assign({}, session.keys);
        k[n.id] = key;
        session.keys = k;
        // Only real files survive a restart; in-memory images are left out
        const img = String(n.image || "");
        // The same notification again (same app, title and text) replaces the
        // older copy instead of piling up; it moves to the top with the new time
        const app = n.appName || n.desktopEntry || "";
        const same = e => e.appName === app && e.summary === (n.summary || "") && e.body === (n.body || "");
        saved.entries = saved.entries.filter(e => !same(e)).concat([{
            key: key, id: n.id, time: Date.now(),
            summary: n.summary || "", body: n.body || "", appName: n.appName || n.desktopEntry || "",
            appIcon: n.appIcon || "", image: img.startsWith("/") || img.startsWith("file:") ? img : ""
        }]).slice(-maxHistory);
    }

    readonly property var liveByKey: {
        const m = {};
        for (const n of server.trackedNotifications.values)
            if (session.keys[n.id])
                m[session.keys[n.id]] = n;
        return m;
    }

    // Everything not yet cleared, newest first (song changes left out). Each
    // row has the notification's fields plus `time` and `live` (or null).
    readonly property var history: saved.entries.slice().reverse().map(e => {
        const live = liveByKey[e.key] || null;
        return {
            key: e.key, id: e.id, time: e.time, live: live,
            summary: e.summary, body: e.body, appName: e.appName, appIcon: e.appIcon,
            image: live ? live.image : e.image
        };
    })

    function forget(key) { saved.entries = saved.entries.filter(e => e.key !== key); }

    // Remove one from the history (and close it, if it's still live)
    function dismiss(row) {
        if (row.live)
            row.live.dismiss();
        forget(row.key);
    }

    // Toasts on screen, newest first
    property var popups: []

    // Spotify's song-change notifications grow out of the bar's media section
    // as a now-playing card (Bar.qml) instead of becoming a toast at the top
    property bool songsAtMedia: true
    signal songChanged()
    signal arrived(var n)                // a new notification is shown (Tofu meows)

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

    // Clicking a toast or a history row: run its default action (if it's
    // still live) and close it. History rows also leave the history.
    function activate(n) {
        const live = n.key !== undefined ? n.live : n;
        if (live) {
            const def = Array.from(live.actions || []).find(a => a.identifier === "default");
            if (def)
                def.invoke();
            live.dismiss();
        }
        if (n.key !== undefined)
            forget(n.key);
    }

    function clearAll() {
        for (const n of Array.from(server.trackedNotifications.values))
            if (!isTransient(n))
                n.dismiss();
        saved.entries = [];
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
            n.closed.connect(() => root.removePopup(n));
            // New ones go into the history; ones brought back after a reload are already there
            if (!root.isTransient(n) && !(n.lastGeneration && session.keys[n.id]))
                root.record(n);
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
            root.arrived(n);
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
        if (app === "bar")   // bar-switch.sh
            return body.includes("vertical") ? "dock_to_right" : body.includes("right bar") ? "dock_to_left"
                 : body.includes("top bar") ? "toolbar" : body.includes("bottom bar") ? "dock_to_bottom" : "top_panel_open";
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
