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

    function toggle() { if (player && player.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player && player.canGoNext) player.next(); }
    function previous() { if (player && player.canGoPrevious) player.previous(); }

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
