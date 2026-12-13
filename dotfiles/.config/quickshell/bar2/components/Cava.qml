// components/Cava.qml
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io 

Item {
    id: root

    height: 40
    clip: true

    property var levels: []
    property bool playing: false

    // Widget visibility now tracks whether a player is actually running,
    // not the current loudness — quiet passages no longer hide it.
    readonly property bool active: playing

    // Mirrored look: thin bars with the bass in the middle, higher bands
    // spreading out to both ends (tapering a little), symmetrical both ways
    readonly property int count: 21              // odd: one middle bar
    readonly property int barW: 2
    readonly property int gap: 2
    function mirrored(i) {
        const lv = levels;
        if (!lv || !lv.length) return 0;
        const c = (count - 1) / 2;
        const d = Math.abs(i - c) / c;           // 0 middle .. 1 ends
        const p = d * (lv.length - 1);
        const a = Math.floor(p), b = Math.min(a + 1, lv.length - 1), f = p - a;
        const v = ((lv[a] || 0) * (1 - f) + (lv[b] || 0) * f) / 100;
        return Math.max(0, Math.min(1, v * (1 - 0.3 * d)));
    }

    readonly property int visualWidth: active ? count * barW + (count - 1) * gap : 0

    width: visualWidth
    implicitWidth: visualWidth

    Behavior on width {
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
        NumberAnimation { duration: 180 }
    }

    opacity: active ? 1.0 : 0.0

    Process {
        command: ["bash", "/home/igor/.config/waybar/scripts/cava.sh"]
        running: true

        stdout: SplitParser {
            splitMarker: "\n"

            onRead: (lineText) => {
                var cleanLine = lineText.trim();
                if (!cleanLine) return;

                try {
                    var data = JSON.parse(cleanLine);
                    if (data && data.values) {
                        root.levels = data.values;
                    }
                    if (data && typeof data.playing === "boolean") {
                        root.playing = data.playing;
                    }
                } catch (e) {
                    // Fail silently for fractional stream buffering splits
                }
            }
        }
    }

    Row {
        id: cavaRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 2
        spacing: root.gap

        Repeater {
            model: root.levels && root.levels.length ? root.count : 0

            delegate: Rectangle {
                width: root.barW
                anchors.verticalCenter: parent.verticalCenter

                height: Math.max(2, root.mirrored(index) * 22)

                radius: 1
                color: theme.accent

                Behavior on height {
                    NumberAnimation { duration: 70 }
                }
            }
        }
    }
}