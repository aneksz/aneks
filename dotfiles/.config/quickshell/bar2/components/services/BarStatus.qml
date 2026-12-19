// components/services/BarStatus.qml
// Small things the island's bar row shows, polled in the background:
//   - Spotify: track, art and position (spotify.sh, every 0.5 s)
//   - weather: icon and temperature (weather.sh, every 10 minutes)
//   - git: uncommitted changes and unpushed commits in ~/Projects/aneks
//     (every 30 s, and when the git panel closes)
// shell.qml re-exports these as root.spotifyTrack, root.gitChanges etc.
import QtQuick
import Quickshell.Io

Item {
    id: status
    visible: false

    // Spotify
    property string spotifyTrack: ""
    property string spotifyArtUrl: ""
    property string spotifyIcon: ""
    property real spotifyPosition: 0
    property real spotifyLength: 0
    property string spotifyStatus: "Paused"

    // Weather
    property string weatherIcon: "❔"
    property string temperature: "--"

    // Git
    property int gitChanges: 0
    property int gitAhead: 0
    function checkGit() {
        gitPoll.running = true;
    }

    Process {
        id: spotifyProc
        command: ["sh", "-c", "/home/igor/.config/waybar/scripts/spotify.sh"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                try {
                    const j = JSON.parse(text.trim());
                    status.spotifyTrack = j.text || "";
                    status.spotifyIcon = j.icon || "";
                    status.spotifyArtUrl = j.art || "";
                    status.spotifyPosition = Number(j.position) || 0;
                    status.spotifyLength = Number(j.length) || 0;
                    status.spotifyStatus = j.status || "Paused";
                } catch (e) {}
            }
        }
    }
    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: if (!spotifyProc.running)
            spotifyProc.running = true
    }

    Process {
        id: weatherProc
        command: ["/home/igor/.config/waybar/scripts/weather.sh"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                const output = text.trim();
                if (!output)
                    return;
                const parts = output.split(/\s+/);
                status.weatherIcon = parts[0] || "❔";
                status.temperature = parts[1] ? parts[1].replace("°C", "") : "--";
            }
        }
    }
    Timer {
        interval: 600000
        running: true
        repeat: true
        onTriggered: if (!weatherProc.running)
            weatherProc.running = true
    }

    Process {
        id: gitPoll
        command: ["bash", "-c", 'cd "$HOME/Projects/aneks" 2>/dev/null || exit 0\n' + 'git status --porcelain | wc -l\n' + 'git rev-list --count @{u}..HEAD 2>/dev/null || echo 0']
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split("\n");
                status.gitChanges = parseInt(v[0]) || 0;
                status.gitAhead = parseInt(v[1]) || 0;
            }
        }
    }
    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: status.checkGit()
    }
}
