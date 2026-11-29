// modules/MediaCell.qml
// Music icon, a small vertical Cava visualiser while audio plays, and the
// "Artist - Track" turned on its side.
// Click: play/pause · scroll: next/previous · right-click: open the details.
import QtQuick

Item {
    id: root

    property var theme
    property var media                   // services/Media.qml
    property bool active: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked
    signal rightClicked
    signal middleClicked

    readonly property bool showWave: media && media.audible && media.levels.length > 0
    readonly property int bars: 8

    visible: media && media.player !== null
    implicitWidth: 38
    property int titleLength: 170
    implicitHeight: visible ? column.implicitHeight + 14 : 0
    Behavior on implicitHeight {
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

    Column {
        id: column
        anchors {
            top: parent.top
            topMargin: 7
            horizontalCenter: parent.horizontalCenter
        }
        spacing: 6

        Text {
            id: icon
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.media && root.media.playing ? "music_note" : "pause"
            color: root.media && root.media.playing ? root.theme.accent : root.theme.fg1
            font {
                family: "Material Symbols Outlined"
                pixelSize: 18
            }
        }

        // Cava: bars grow sideways from the centre line, stacked top to bottom
        Column {
            id: wave
            anchors.horizontalCenter: parent.horizontalCenter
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
                    // Average neighbouring Cava bands down to `bars` rows
                    readonly property real level: {
                        const lv = root.media ? root.media.levels : [];
                        if (!lv.length)
                            return 0;
                        const per = lv.length / root.bars;
                        let sum = 0, n = 0;
                        for (let i = Math.floor(index * per); i < Math.floor((index + 1) * per); i++) {
                            sum += lv[i] || 0;
                            n++;
                        }
                        return n ? sum / n / 100 : 0;
                    }
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.max(3, 24 * level)
                    height: 2
                    radius: 1
                    color: root.theme.accent
                    opacity: 0.45 + 0.55 * level
                    Behavior on width {
                        NumberAnimation {
                            duration: 80
                        }
                    }
                }
            }
        }

        VerticalText {
            anchors.horizontalCenter: parent.horizontalCenter
            theme: root.theme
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
