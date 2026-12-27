// cards/MediaCard.qml
// Album art, track, progress and controls for the current player.
// The lyrics button grows the card with the song's synced lyrics (from
// services/Media.qml, the same as the control centre's Media page).
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var media                  // services/Media.qml

    readonly property var player: media ? media.player : null
    readonly property real length: player && player.lengthSupported ? player.length : 0
    property real position: 0

    function time(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // MPRIS doesn't push position updates; poll while visible
    Timer {
        interval: 1000
        running: root.visible && root.player !== null
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.player && root.player.positionSupported ? root.player.position : 0
    }

    readonly property bool lyricsOn: !!(media && media.cardLyrics)
    Component.onCompleted: if (media) media.cardLyricsShown = Qt.binding(() => root.visible && root.lyricsOn)
    Component.onDestruction: if (media) media.cardLyricsShown = false

    spacing: 14
    width: 320

    RowLayout {
        Layout.fillWidth: true
        spacing: 14

        Rectangle {
            implicitWidth: 72
            implicitHeight: 72
            radius: 12
            color: root.theme.surfaceAlt
            clip: true

            Image {
                anchors.fill: parent
                source: root.media ? root.media.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: !root.media || root.media.artUrl === ""
                text: "music_note"
                color: root.theme.inactive
                font {
                    family: "Material Symbols Outlined"
                    pixelSize: 30
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: root.media && root.media.title !== "" ? root.media.title : "Nothing playing"
                color: root.theme.fg
                elide: Text.ElideRight
                font {
                    family: root.theme.font
                    pixelSize: 15
                    bold: true
                }
            }
            Text {
                Layout.fillWidth: true
                text: root.media ? root.media.artist : ""
                color: root.theme.fg1
                elide: Text.ElideRight
                font {
                    family: root.theme.font
                    pixelSize: 12
                }
            }
            Text {
                Layout.fillWidth: true
                text: root.player ? (root.player.identity || "") : ""
                color: root.theme.inactive
                font {
                    family: root.theme.font
                    pixelSize: 11
                }
            }
        }
    }

    // Progress; click to seek
    ColumnLayout {
        Layout.fillWidth: true
        visible: root.length > 0
        spacing: 4

        Rectangle {
            Layout.fillWidth: true
            height: 6
            radius: 3
            color: root.theme.surfaceAlt
            Rectangle {
                width: parent.width * Math.min(1, root.position / root.length)
                height: parent.height
                radius: 3
                color: root.theme.accent
                Behavior on width {
                    NumberAnimation {
                        duration: 900
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                enabled: !!(root.player && root.player.canSeek)
                onClicked: e => {
                    root.player.position = root.length * Math.max(0, Math.min(1, e.x / width));
                    root.position = root.player.position;
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.time(root.position)
                color: root.theme.fg1
                font {
                    family: root.theme.font
                    pixelSize: 11
                    features: {
                        "tnum": 1
                    }
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: root.time(root.length)
                color: root.theme.fg1
                font {
                    family: root.theme.font
                    pixelSize: 11
                    features: {
                        "tnum": 1
                    }
                }
            }
        }
    }

    // Controls, with the lyrics button at the right
    Item {
        Layout.fillWidth: true
        implicitHeight: controls.height
    Row {
        id: controls
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            theme: root.theme
            icon: "skip_previous"
            size: 40
            onClicked: root.media.previous()
        }
        IconButton {
            theme: root.theme
            filled: true
            size: 48
            icon: root.media && root.media.playing ? "pause" : "play_arrow"
            onClicked: root.media.toggle()
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            theme: root.theme
            icon: "skip_next"
            size: 40
            onClicked: root.media.next()
        }
    }
        IconButton {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            theme: root.theme
            icon: "lyrics"
            size: 34
            filled: root.lyricsOn
            onClicked: {
                root.media.cardLyrics = !root.media.cardLyrics;
                if (root.media.cardLyrics) root.media.updateLyricIndex();
            }
        }
    }

    // Lyrics: five lines, the one being sung in the middle
    Item {
        id: lyricsBox
        Layout.fillWidth: true
        visible: root.lyricsOn
        implicitHeight: 170
        clip: true

        ListView {
            id: lyricsList
            anchors.fill: parent
            visible: root.media.hasLyrics
            model: root.media ? root.media.lyricLines : []
            interactive: false
            spacing: 8
            currentIndex: Math.max(0, root.media ? root.media.lyricIndex : 0)
            highlight: Item {}
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: height / 2 - 12
            preferredHighlightEnd: height / 2 + 12
            highlightMoveDuration: 380
            highlightMoveVelocity: -1

            delegate: Text {
                required property var modelData
                required property int index
                readonly property int cur: root.media ? root.media.lyricIndex : -1
                readonly property bool isCurrent: index === cur

                width: ListView.view.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: modelData.text !== "" ? modelData.text : "♪"
                color: isCurrent ? root.theme.accent : root.theme.fg
                opacity: isCurrent ? 1 : Math.max(0.15, 0.55 - Math.abs(index - cur) * 0.15)
                font { family: root.theme.font; pixelSize: 13; bold: isCurrent }
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Behavior on color { ColorAnimation { duration: 220 } }

                // click a line to jump the song there
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.media.seek(modelData.t); root.position = modelData.t; root.media.updateLyricIndex(); }
                }
            }
        }

        // No lyrics / still looking
        Text {
            anchors.centerIn: parent
            visible: !root.media.hasLyrics
            text: !root.player ? "Nothing playing"
                : root.media.lyricsLoading ? "Finding lyrics…" : "No synced lyrics for this song"
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 12 }
        }
    }
}
