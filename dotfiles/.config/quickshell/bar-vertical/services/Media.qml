// services/Media.qml
// The player to show: Spotify if it's open, otherwise whatever is playing,
// otherwise the first MPRIS player. Plus Cava levels while audio plays.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: root
    visible: false

    readonly property var players: Mpris.players.values
    readonly property var player: {
        const ps = players;
        return ps.find(p => (p.identity || "").toLowerCase().includes("spotify"))
            ?? ps.find(p => p.isPlaying)
            ?? ps[0] ?? null;
    }
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string artUrl: player ? (player.trackArtUrl || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""

    // The cover as a file on disk, for things that can only read local files
    // (Quickshell's ColorQuantizer, which colours the media card's progress
    // bar). Local covers are used as they are; web ones (Spotify's) are
    // saved once to ~/.cache/quickshell/covers and reused.
    property string artFile: ""
    onArtUrlChanged: {
        if (artUrl === "" ) { artFile = ""; return; }
        if (artUrl.startsWith("file://")) { artFile = artUrl; return; }
        if (!/^https?:\/\//.test(artUrl)) { artFile = ""; return; }
        const path = Quickshell.env("HOME") + "/.cache/quickshell/covers/" + Qt.md5(artUrl) + ".img";
        coverFetch.target = path;
        coverFetch.command = ["sh", "-c",
            '[ -s "$2" ] || { mkdir -p "$(dirname "$2")" && curl -sfL --max-time 15 -o "$2.part" "$1" && mv "$2.part" "$2"; }',
            "sh", artUrl, path];
        coverFetch.running = false;
        coverFetch.running = true;
    }
    Process {
        id: coverFetch
        property string target: ""
        onExited: code => root.artFile = code === 0 ? "file://" + target : ""
    }

    readonly property real length: player && player.lengthSupported ? player.length : 0
    readonly property string identity: player ? (player.identity || "") : ""

    function toggle() { if (player && player.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player && player.canGoNext) player.next(); }
    function previous() { if (player && player.canGoPrevious) player.previous(); }
    function seek(s) { if (player && player.canSeek) player.position = Math.max(0, Math.min(length, s)); }
    function position() { return player && player.positionSupported ? player.position : 0; }

    // Shuffle and repeat (None -> Playlist -> Track)
    readonly property bool shuffle: player && player.shuffleSupported ? player.shuffle : false
    readonly property int loop: player && player.loopSupported ? player.loopState : MprisLoopState.None
    function toggleShuffle() { if (player && player.shuffleSupported && player.canControl) player.shuffle = !player.shuffle; }
    function cycleLoop() {
        if (!player || !player.loopSupported || !player.canControl) return;
        player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                         : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
    }

    // ── Synced lyrics (lrclib.net, same as bar2) ────────────────
    property bool cardLyrics: false         // the bar's media card: lyrics button on (kept while it's closed)
    property bool cardLyricsShown: false    // …and the card is on screen
    property var lyricLines: []             // [{ t: seconds, text }]
    readonly property bool hasLyrics: lyricLines.length > 0
    property bool lyricsLoading: false
    property int lyricIndex: -1
    readonly property real lyricLead: 0.25  // show each line a touch early
    readonly property string trackKey: artist + "\u0001" + title

    function parseLrc(lrc) {
        const out = [];
        const re = /\[(\d+):(\d+(?:\.\d+)?)\]/g;
        const rows = (lrc || "").split("\n");
        for (const raw of rows) {
            const stamps = [];
            let m;
            re.lastIndex = 0;
            while ((m = re.exec(raw)) !== null)
                stamps.push(parseInt(m[1]) * 60 + parseFloat(m[2]));
            const text = raw.replace(re, "").trim();
            for (const t of stamps) out.push({ t: t, text: text });
        }
        out.sort((a, b) => a.t - b.t);
        return out;
    }

    function updateLyricIndex() {
        const p = position() + lyricLead;
        let i = -1;
        for (let k = 0; k < lyricLines.length; k++) {
            if (lyricLines[k].t <= p) i = k;
            else break;
        }
        if (i !== lyricIndex) lyricIndex = i;
    }

    function fetchLyrics() {
        lyricLines = [];
        lyricIndex = -1;
        if (artist === "" || title === "") { lyricsLoading = false; return; }
        lyricsLoading = true;
        lyricsProc.key = trackKey;
        lyricsProc.command = ["curl", "-sf", "--max-time", "8", "-A", "quickshell-bar-vertical-lyrics",
            "https://lrclib.net/api/search?artist_name=" + encodeURIComponent(artist) + "&track_name=" + encodeURIComponent(title)];
        lyricsProc.running = false;
        Qt.callLater(() => lyricsProc.running = true);
    }

    // title, artist and length change separately on a song change; wait for all three
    // new song: look up its lyrics, and (Spotify) its liked state and queue
    onTrackKeyChanged: {
        lyricsFetchTimer.restart();
        if (isSpotify) spotifyTimer.restart();
    }
    Timer { id: lyricsFetchTimer; interval: 600; onTriggered: root.fetchLyrics() }
    Component.onCompleted: lyricsFetchTimer.restart()

    Process {
        id: lyricsProc
        property string key: ""
        stdout: StdioCollector {
            onStreamFinished: {
                if (lyricsProc.key !== root.trackKey) return;   // answer for an older song
                root.lyricsLoading = false;
                let results = [];
                try { results = JSON.parse(text); } catch (e) { results = []; }
                // synced lyrics only, from the result whose length matches this track
                let best = null;
                for (const r of results) {
                    if (!r.syncedLyrics) continue;
                    const diff = root.length > 0 ? Math.abs((r.duration || 0) - root.length) : 0;
                    if (diff > 3) continue;
                    if (!best || diff < best.diff) best = { r: r, diff: diff };
                }
                root.lyricLines = best ? root.parseLrc(best.r.syncedLyrics) : [];
                root.updateLyricIndex();
            }
        }
        onExited: code => { if (code !== 0 && lyricsProc.key === root.trackKey) root.lyricsLoading = false; }
    }

    Timer {
        interval: 100
        repeat: true
        running: root.hasLyrics && root.cardLyricsShown
        onTriggered: root.updateLyricIndex()
    }

    // ── Spotify: like button and queue (Web API, scripts/spotify-api.py) ──
    // Only for the Spotify app. "login" until you've connected it once (the
    // media card shows how), then the current song's liked state and what's
    // up next, checked when the song changes and while a card shows them.
    readonly property bool isSpotify: identity.toLowerCase().includes("spotify")
    property string spotifyState: "unknown"   // "unknown", "login", "ok", "offline", "error"
    property string spotifyError: ""
    property bool liked: false
    property string likedUri: ""
    property var queue: []                    // [{ uri, name, artist, art }]
    property bool spotifyBusy: false
    property bool queueWanted: false          // a card is showing the queue
    property bool cardQueue: false            // the media card's queue button is on
    readonly property string spotifyScript: Quickshell.env("HOME") + "/.config/quickshell/scripts/spotify-api.py"

    function spotifyRefresh() {
        if (!isSpotify || spotifyNow.running) return;
        spotifyNow.running = true;
    }
    function toggleLike() {
        if (spotifyState !== "ok" || likedUri === "" || spotifyLike.running) return;
        const on = !liked;
        liked = on;                           // show it straight away
        spotifyLike.command = ["python3", spotifyScript, on ? "like" : "unlike", likedUri];
        spotifyLike.running = true;
    }
    // Connect: takes the Client ID from the clipboard (or the one saved
    // before), then opens Spotify's sign-in page in the browser
    function spotifyLogin() {
        if (spotifyLoginProc.running) return;
        spotifyError = "";
        spotifyBusy = true;
        spotifyLoginProc.command = ["sh", "-c", 'python3 "$1" login "$(wl-paste -n 2>/dev/null | head -c 200 | tr -d "[:space:]")"',
                                    "sh", spotifyScript];
        spotifyLoginProc.running = true;
    }
    function spotifyLogout() {
        Quickshell.execDetached(["python3", spotifyScript, "logout"]);
        spotifyState = "login";
        liked = false;
        queue = [];
    }
    function readSpotify(text) {
        let d;
        try { d = JSON.parse(String(text).trim().split("\n").pop()); } catch (e) { return null; }
        if (!d.ok) {
            spotifyState = d.error === "login" ? "login" : d.error === "offline" ? "offline" : "error";
            spotifyError = d.error === "login" || d.error === "offline" ? "" : (d.error || "");
        }
        return d;
    }

    // the song changed: ask a moment later, once Spotify has moved on too
    onIsSpotifyChanged: if (isSpotify) spotifyTimer.restart()
    Timer { id: spotifyTimer; interval: 1200; onTriggered: root.spotifyRefresh() }
    // the queue can change without the song changing; keep it fresh while shown
    Timer {
        interval: 15000
        repeat: true
        running: root.queueWanted && root.isSpotify && root.spotifyState === "ok"
        onTriggered: root.spotifyRefresh()
    }
    onQueueWantedChanged: if (queueWanted) spotifyRefresh()

    Process {
        id: spotifyNow
        command: ["python3", root.spotifyScript, "now"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = root.readSpotify(text);
                if (!d || !d.ok) return;
                root.spotifyState = "ok";
                root.liked = !!d.liked;
                root.likedUri = d.current ? d.current.uri : "";
                root.queue = d.queue || [];
            }
        }
    }
    Process {
        id: spotifyLike
        stdout: StdioCollector {
            onStreamFinished: {
                const d = root.readSpotify(text);
                if (!d || !d.ok) root.spotifyRefresh();   // didn't take: show the real state
            }
        }
    }
    Process {
        id: spotifyLoginProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.spotifyBusy = false;
                const d = root.readSpotify(text);
                if (d && d.ok) { root.spotifyState = "ok"; root.spotifyRefresh(); }
                else if (d && d.error && d.error !== "login") { root.spotifyState = "login"; root.spotifyError = d.error; }
            }
        }
    }

    // ── Cava ────────────────────────────────────────────────────
    // cava.sh prints one JSON object per frame: {"values":[0-100, ...], "playing": bool}
    // ("playing" turns false only after a stretch of real silence, so it doesn't flicker)
    property var levels: []
    property bool audible: false

    Process {
        running: true
        command: ["bash", Quickshell.env("HOME") + "/.config/waybar/scripts/cava.sh"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    if (d && d.values) {
                        root.levels = d.values;
                        root.audible = d.playing !== false;
                    }
                } catch (e) {}
            }
        }
    }
}
