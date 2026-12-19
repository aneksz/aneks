// components/services/NotificationService.qml
// The notification server. Every notification gets a stable key and its
// first-seen time (both kept across reloads), goes into the saved history
// (except Spotify's track pop-ups), and is handed to the island as a toast
// via `toast(n)` the first time it's seen.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../singletons"

Item {
    id: service
    visible: false

    // Keys already shown as a toast (JSON), so a reload doesn't show them again
    property alias seenJson: persist.seenJson
    // The server itself, for the hub's notification list
    readonly property alias server: notificationServer

    signal toast(var notification)

    // Forget a key, so the same notification can toast again
    function forget(key) {
        try {
            const seen = JSON.parse(persist.seenJson);
            delete seen[key];
            persist.seenJson = JSON.stringify(seen);
        } catch (e) {}
    }

    PersistentProperties {
        id: persist
        reloadableId: "notificationHistoryStateCache"

        property string timestampsJson: "{}"
        property string seenJson: "{}"
    }

    NotificationServer {
        id: notificationServer
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        persistenceSupported: true

        onNotification: function (n) {
            if (!n)
                return;

            const app = String(n.appName || n.desktopEntry || "").toLowerCase();
            const isSpotify = app.includes("spotify");
            const isBetterbird = app.includes("betterbird") || app.includes("thunderbird");

            n.tracked = true;
            n.isSpotifyTransient = isSpotify;

            let key = String(n.id || (n.summary + n.body));
            if (isBetterbird)
                key = key + "_" + Date.now();
            n.historyKey = key;

            let timestamps = {};
            let seen = {};
            try {
                timestamps = JSON.parse(persist.timestampsJson);
                seen = JSON.parse(persist.seenJson);
            } catch (e) { /* start with clean dictionaries */ }

            if (!timestamps[key]) {
                timestamps[key] = Date.now();
                persist.timestampsJson = JSON.stringify(timestamps);
            }
            n.timestamp = timestamps[key];

            if (!isSpotify)
                NotificationHistory.addEntry(key, n.summary, n.body, n.timestamp, app);

            if (n.lastGeneration || seen[key])
                return;

            seen[key] = true;
            persist.seenJson = JSON.stringify(seen);
            service.toast(n);
        }
    }
}
