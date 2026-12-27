// cards/MediaCard.qml
// Album art, track, progress and controls for the current player.
// The lyrics button grows the card with the song's synced lyrics (from
// services/Media.qml, the same as the control centre's Media page).
// For Spotify: a heart to like the song, and a queue button for what's up
// next (Spotify's Web API; the first time, the card shows how to connect).
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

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
    readonly property bool spotify: !!(media && media.isSpotify)
    readonly property bool queueOn: spotify && !!media.cardQueue
    // the queue button or heart pressed before Spotify is connected
    property bool connectOpen: false
    readonly property bool needsLogin: spotify && media.spotifyState === "login"
    onNeedsLoginChanged: if (!needsLogin) connectOpen = false

    function openQueue() {
        if (needsLogin) { connectOpen = !connectOpen; return; }
        media.cardQueue = !media.cardQueue;
        if (media.cardQueue) media.cardLyrics = false;
    }
    function like() {
        if (needsLogin) { connectOpen = true; return; }
        media.toggleLike();
    }
    Component.onCompleted: if (media) {
        media.cardLyricsShown = Qt.binding(() => root.visible && root.lyricsOn);
        media.queueWanted = Qt.binding(() => root.visible && root.queueOn);
        media.spotifyRefresh();
    }
    Component.onDestruction: if (media) { media.cardLyricsShown = false; media.queueWanted = false; }

    spacing: 14
    width: 380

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

        // Like (Spotify)
        MouseArea {
            id: heart
            Layout.alignment: Qt.AlignTop
            visible: root.spotify
            implicitWidth: 30
            implicitHeight: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.like()
            Text {
                anchors.centerIn: parent
                text: "favorite"
                color: root.media && root.media.liked ? root.theme.accent
                     : heart.containsMouse ? root.theme.fg : root.theme.fg1
                font {
                    family: "Material Symbols Outlined"
                    pixelSize: 22
                    variableAxes: { "FILL": root.media && root.media.liked ? 1 : 0 }
                }
                scale: heart.pressed ? 0.85 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }
                Behavior on color { ColorAnimation { duration: 160 } }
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
        spacing: 12
        SmallToggle {
            anchors.verticalCenter: parent.verticalCenter
            icon: "shuffle"
            lit: !!(root.media && root.media.shuffle)
            enabled: !!(root.player && root.player.shuffleSupported)
            onClicked: root.media.toggleShuffle()
        }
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
        // repeat: off → playlist → this song
        SmallToggle {
            anchors.verticalCenter: parent.verticalCenter
            readonly property int loop: root.media ? root.media.loop : MprisLoopState.None
            icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
            lit: loop !== MprisLoopState.None
            enabled: !!(root.player && root.player.loopSupported)
            onClicked: root.media.cycleLoop()
        }
    }
        IconButton {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            visible: root.spotify
            theme: root.theme
            icon: "queue_music"
            size: 34
            filled: root.queueOn || root.connectOpen
            onClicked: root.openQueue()
        }
        IconButton {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            theme: root.theme
            icon: "lyrics"
            size: 34
            filled: root.lyricsOn
            onClicked: {
                root.media.cardLyrics = !root.media.cardLyrics;
                if (root.media.cardLyrics) { root.media.cardQueue = false; root.connectOpen = false; root.media.updateLyricIndex(); }
            }
        }
    }

    // Lyrics: five lines, the one being sung in the middle
    Item {
        id: lyricsBox
        Layout.fillWidth: true
        visible: root.lyricsOn && !root.queueOn && !root.connectOpen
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

    // Up next (Spotify)
    Item {
        Layout.fillWidth: true
        visible: root.queueOn && !root.connectOpen
        implicitHeight: 226
        clip: true

        Text {
            id: upNext
            text: "Up next"
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.6 }
        }
        ListView {
            anchors { fill: parent; topMargin: upNext.height + 8 }
            model: root.media ? root.media.queue : []
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            delegate: Row {
                required property var modelData
                required property int index
                width: ListView.view.width
                spacing: 10
                Rectangle {
                    width: 36
                    height: 36
                    radius: 6
                    color: root.theme.surfaceAlt
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: modelData.art || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize { width: 72; height: 72 }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 46
                    Text {
                        width: parent.width
                        text: modelData.name
                        color: index === 0 ? root.theme.fg : Qt.alpha(root.theme.fg, 0.85)
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 13; weight: index === 0 ? Font.DemiBold : Font.Normal }
                    }
                    Text {
                        width: parent.width
                        text: modelData.artist
                        color: root.theme.fg1
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 11 }
                    }
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: !root.media || root.media.queue.length === 0
            text: root.media && root.media.spotifyState === "offline" ? "Can't reach Spotify right now"
                : root.media && root.media.spotifyState === "ok" ? "Nothing queued" : "Loading…"
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 12 }
        }
    }

    // Connect Spotify (first time): steps, then one button
    ColumnLayout {
        Layout.fillWidth: true
        visible: root.connectOpen
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: "Connect Spotify"
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
        }
        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            linkColor: root.theme.accent
            onLinkActivated: l => Qt.openUrlExternally(l)
            text: "1. Create an app at <a href='https://developer.spotify.com/dashboard'>developer.spotify.com/dashboard</a> and tick <b>Web API</b>.<br>"
                + "2. Set its redirect URI to <b>http://127.0.0.1:8898/callback</b><br>"
                + "3. Copy the app's <b>Client ID</b>, then press Connect and allow it in the browser."
            color: root.theme.fg1
            lineHeight: 1.15
            font { family: root.theme.font; pixelSize: 12 }
            HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 10
            Rectangle {
                implicitWidth: connectLabel.implicitWidth + 28
                implicitHeight: 32
                radius: 16
                color: connectMouse.containsMouse ? Qt.lighter(root.theme.accent, 1.1) : root.theme.accent
                opacity: root.media && root.media.spotifyBusy ? 0.6 : 1
                Text {
                    id: connectLabel
                    anchors.centerIn: parent
                    text: root.media && root.media.spotifyBusy ? "Waiting for the browser…" : "Connect"
                    color: root.theme.bg
                    font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                }
                MouseArea {
                    id: connectMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.media.spotifyLogin()
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.media ? root.media.spotifyError : ""
                color: root.theme.error
                wrapMode: Text.WordWrap
                font { family: root.theme.font; pixelSize: 11 }
            }
        }
    }

    // Shuffle / repeat: a plain icon, accent with a dot under it while on
    component SmallToggle: Rectangle {
        id: st
        property string icon
        property bool lit: false
        signal clicked()
        implicitWidth: 32
        implicitHeight: 32
        radius: 16
        opacity: enabled ? 1 : 0.35
        color: stMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: st.icon
            color: st.lit ? root.theme.accent : root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 19 }
        }
        Rectangle {
            width: 4; height: 4; radius: 2
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
            color: root.theme.accent
            opacity: st.lit ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        MouseArea {
            id: stMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: st.clicked()
        }
    }
}
