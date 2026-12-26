// modules/MediaCell.qml
// Music icon, a small vertical Cava visualiser while audio plays, and the
// "Artist - Track" turned on its side. On the top bar it all sits in a row.
// Click: play/pause · scroll: next/previous · right-click: open the details.
import QtQuick

Item {
    id: root

    property var theme
    property var media                   // services/Media.qml
    property bool active: false
    property bool horizontal: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked
    signal rightClicked
    signal middleClicked

    readonly property bool showWave: waveAllowed && media && media.audible && media.levels.length > 0
    readonly property int bars: 11       // odd, so the bass sits on one middle bar

    // Mirrored spectrum: the bass in the middle bar, higher bands spreading
    // out to both ends (and tapering a little), so the wave is symmetrical.
    // i: bar index, n: bar count, lv: Cava levels 0-100. Returns 0-1.
    function mirrored(i, n, lv) {
        if (!lv || !lv.length) return 0;
        const c = (n - 1) / 2;
        const d = c > 0 ? Math.abs(i - c) / c : 0;           // 0 middle .. 1 ends
        const p = d * (lv.length - 1);
        const a = Math.floor(p), b = Math.min(a + 1, lv.length - 1), f = p - a;
        const v = ((lv[a] || 0) * (1 - f) + (lv[b] || 0) * f) / 100;
        return Math.max(0, Math.min(1, v * (1 - 0.3 * d)));
    }

    property bool allowed: true          // the Bar tab can switch it off
    property bool waveAllowed: true      // …and the Cava bars
    visible: allowed && media && media.player !== null
    property int titleLength: 170
    // Side bar: the cell's height without the title (padding, icon, Cava),
    // so the bar can work out how long the title may be
    readonly property real chrome: 14 + icon.implicitHeight + column.spacing
        + (wave.visible ? wave.implicitHeight + column.spacing : 0)
    implicitWidth: horizontal ? (visible ? column.implicitWidth + 20 : 0) : 38
    implicitHeight: horizontal ? 38 : (visible ? column.implicitHeight + 14 : 0)
    Behavior on implicitWidth {
        enabled: root.horizontal
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }
    Behavior on implicitHeight {
        enabled: !root.horizontal
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.active ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18) : mouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Line {
        id: column
        horizontal: root.horizontal
        // side bar: pinned to the top while the height animates; top bar: pinned left
        x: root.horizontal ? 10 : (parent.width - width) / 2
        y: root.horizontal ? (parent.height - height) / 2 : 7
        spacing: 6

        Text {
            id: icon
            text: root.media && root.media.playing ? "music_note" : "pause"
            color: root.media && root.media.playing ? root.theme.accent : root.theme.fg1
            font {
                family: "Material Symbols Outlined"
                pixelSize: 18
            }
        }

        // Cava: bars grow from the centre line (sideways on the side bar,
        // up and down on the top bar), mirrored with the bass in the middle
        Line {
            id: wave
            horizontal: root.horizontal
            spacing: 2
            visible: root.showWave
            opacity: root.showWave ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }
            }

            Repeater {
                model: root.bars
                Rectangle {
                    readonly property real level: root.mirrored(index, root.bars, root.media ? root.media.levels : [])
                    readonly property real len: Math.max(3, (root.horizontal ? 20 : 24) * level)
                    width: root.horizontal ? 2 : len
                    height: root.horizontal ? len : 2
                    radius: 1
                    color: root.theme.accent
                    opacity: 0.45 + 0.55 * level
                    Behavior on width {
                        NumberAnimation {
                            duration: 80
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: 80
                        }
                    }
                }
            }
        }

        VerticalText {
            theme: root.theme
            horizontal: root.horizontal
            // "Artist - Track", like bar2; just the track when there is no artist
            text: !root.media ? "" : root.media.artist !== "" ? root.media.artist + " - " + root.media.title : root.media.title
            color: root.media && root.media.playing ? root.theme.fg : root.theme.fg1
            maxLength: root.titleLength
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : e.button === Qt.MiddleButton ? root.middleClicked() : root.clicked()
        onWheel: e => e.angleDelta.y > 0 ? root.media.previous() : root.media.next()
    }
}
