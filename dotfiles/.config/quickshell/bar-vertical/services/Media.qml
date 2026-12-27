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
    property bool lyricsOpen: true          // the Media page remembers whether they're showing
    property bool lyricsWanted: false       // set by the Media page while it's on screen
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
    onTrackKeyChanged: lyricsFetchTimer.restart()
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
        running: root.hasLyrics && ((root.lyricsWanted && root.lyricsOpen) || root.cardLyricsShown)
        onTriggered: root.updateLyricIndex()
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
