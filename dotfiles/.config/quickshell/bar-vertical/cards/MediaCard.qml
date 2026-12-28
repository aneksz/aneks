// cards/MediaCard.qml
// The current player, laid out side by side: cover on the left; title (with
// the heart), artist and album beside it, queue + lyrics top right, playback
// controls under them, and progress along the bottom.
// The lyrics button grows the card with the song's synced lyrics (from
// services/Media.qml, the same as the control centre's Media page).
// For Spotify: a heart to like the song, and a queue button for what's up
// next (Spotify's Web API; the first time, the card shows how to connect).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets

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

    // ── Cover colour ──
    // The progress bar and play button take the most vivid colour in the cover, made light
    // or dark enough (and colourful enough) to stand out on the card; the
    // theme's accent until the cover's been read, or for a grey cover.
    ColorQuantizer {
        id: coverColours
        // a file on disk: it can't read web addresses (services/Media.qml saves them)
        source: root.media ? root.media.artFile : ""
        depth: 4                        // up to 16 colours, so small vivid bits survive
        rescaleSize: 64                 // read a small copy; plenty for colour
    }
    readonly property bool darkCard: (theme.bg.r * 0.299 + theme.bg.g * 0.587 + theme.bg.b * 0.114) < 0.5
    readonly property color coverColour: {
        let best = null, bestScore = 0;
        for (const c of coverColours.colors) {
            const score = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.5) * 1.4);
            if (score > bestScore) { bestScore = score; best = c; }
        }
        // only a truly grey cover (black and white) keeps the accent; muted
        // colours are lifted so they still read as a colour on the bar
        if (best === null || best.hslSaturation < 0.08)
            return theme.accent;
        const l = darkCard ? Math.max(best.hslLightness, 0.6) : Math.min(best.hslLightness, 0.42);
        return Qt.hsla(best.hslHue, Math.max(best.hslSaturation, 0.55), Math.min(l, 0.75), 1);
    }

    // ── Look: change these to taste ──
    property int coverSize: 140         // the cover's width and height
    property int coverRadius: 22        // how round the cover's corners are (half coverSize = a circle)

    spacing: 14
    width: 420
    implicitWidth: 420              // long titles never widen the card

    // Cover on the left, as tall as everything beside it: the title (with
    // the heart), artist and album, queue + lyrics top right, then the
    // playback controls centred, and the progress bar under them
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        // ClippingRectangle, so the picture itself gets the round corners
        // (a plain Rectangle's clip cuts square)
        ClippingRectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: root.coverSize
            implicitHeight: root.coverSize
            radius: root.coverRadius
            color: root.theme.surfaceAlt

            Image {
                anchors.fill: parent
                source: root.media ? root.media.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize { width: 280; height: 280 }
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: !root.media || root.media.artUrl === ""
                text: "music_note"
                color: root.theme.inactive
                font { family: "Material Symbols Outlined"; pixelSize: 40 }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1         // take the space that's left, never ask for more
            Layout.minimumHeight: root.coverSize     // grows if the title takes two lines
            spacing: 0

            // Title + heart, artist, album; queue and lyrics top right
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                ColumnLayout {
                    id: textCol
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 1

                    RowLayout {
                        id: titleRow
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        spacing: 4
                        Text {
                            // as wide as it needs, up to the column minus the heart
                            // (from the column, not this row, which it would widen)
                            Layout.preferredWidth: Math.min(implicitWidth, textCol.width - (heart.visible ? heart.width + 4 : 0))
                            text: root.media && root.media.title !== "" ? root.media.title : "Nothing playing"
                            color: root.theme.fg
                            // long titles wrap onto a second line, then end in "…"
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            lineHeight: 0.95
                            font { family: root.theme.font; pixelSize: 17; weight: Font.Bold }
                        }
                        // Like (Spotify)
                        MouseArea {
                            id: heart
                            Layout.alignment: Qt.AlignTop
                            visible: root.spotify
                            implicitWidth: 24
                            implicitHeight: 24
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
                                    pixelSize: 19
                                    variableAxes: { "FILL": root.media && root.media.liked ? 1 : 0 }
                                }
                                scale: heart.pressed ? 0.85 : 1
                                Behavior on scale { NumberAnimation { duration: 90 } }
                                Behavior on color { ColorAnimation { duration: 160 } }
                            }
                        }
                        Item { Layout.fillWidth: true }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.media ? root.media.artist : ""
                        color: root.theme.fg1
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 13 }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        // the album (Spotify gives it); otherwise the player's name
                        text: root.media && root.media.album !== "" ? root.media.album
                            : root.player ? (root.player.identity || "") : ""
                        color: root.theme.accent
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                    }
                }

                // Queue + lyrics: they change what the card shows, so they
                // sit apart from the playback buttons
                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: sideRow.implicitWidth + 8
                    implicitHeight: 34
                    radius: 17
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(root.theme.fg1.r, root.theme.fg1.g, root.theme.fg1.b, 0.3)
                    Row {
                        id: sideRow
                        anchors.centerIn: parent
                        spacing: 0
                        SmallToggle {
                            visible: root.spotify
                            icon: "queue_music"
                            lit: root.queueOn || root.connectOpen
                            onClicked: root.openQueue()
                        }
                        SmallToggle {
                            icon: "lyrics"
                            lit: root.lyricsOn
                            onClicked: {
                                root.media.cardLyrics = !root.media.cardLyrics;
                                if (root.media.cardLyrics) { root.media.cardQueue = false; root.connectOpen = false; root.media.updateLyricIndex(); }
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }

            // Playback: shuffle, back, play, next, repeat
            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6
                SmallToggle {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "shuffle"
                    lit: !!(root.media && root.media.shuffle)
                    enabled: !!(root.player && root.player.shuffleSupported)
                    onClicked: root.media.toggleShuffle()
                }
                SmallToggle {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "skip_previous"
                    iconSize: 26
                    plain: true
                    onClicked: root.media.previous()
                }
                IconButton {
                    theme: root.theme
                    filled: true
                    fillColor: root.coverColour      // follows the cover, like the progress bar
                    size: 44
                    icon: root.media && root.media.playing ? "pause" : "play_arrow"
                    onClicked: root.media.toggle()
                }
                SmallToggle {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "skip_next"
                    iconSize: 26
                    plain: true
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

            // Progress: time played, the bar (click to seek), time left
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                visible: root.length > 0
                spacing: 8

                Text {
                    text: root.time(root.position)
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                }
                Rectangle {
                    Layout.fillWidth: true
                    height: 5
                    radius: 2.5
                    color: root.theme.surfaceAlt
                    Rectangle {
                        width: parent.width * Math.min(1, root.position / root.length)
                        height: parent.height
                        radius: 2.5
                        color: root.coverColour
                        Behavior on width { NumberAnimation { duration: 900 } }
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        enabled: !!(root.player && root.player.canSeek)
                        onClicked: e => {
                            root.player.position = root.length * Math.max(0, Math.min(1, (e.x - 8) / (width - 16)));
                            root.position = root.player.position;
                        }
                    }
                }
                Text {
                    text: "-" + root.time(root.length - root.position)
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                }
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
        property int iconSize: 19
        property bool plain: false          // back / next: brighter, never lit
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
            color: st.lit ? root.theme.accent : st.plain ? root.theme.fg : root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: st.iconSize; variableAxes: { "FILL": st.plain ? 1 : 0 } }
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
