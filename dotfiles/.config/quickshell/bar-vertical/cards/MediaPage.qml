// cards/MediaPage.qml
// The control centre's Media tab: big cover, draggable seek bar, shuffle and
// repeat, a Cava strip, and synced lyrics (or a large visualiser when they're
// hidden) filling the rest of the page. Lyrics come from services/Media.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import Quickshell.Widgets

ColumnLayout {
    id: root
    property var theme
    property var media                  // services/Media.qml
    property int pageHeight: 520

    readonly property bool hasPlayer: media && media.player !== null
    readonly property real length: media ? media.length : 0
    property real position: 0

    // Seek bar drag state
    property bool dragging: false
    property real dragFrac: 0
    readonly property real shownFrac: dragging ? dragFrac : (length > 0 ? Math.min(1, position / length) : 0)

    function time(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // Lyrics only tick while this page is on screen
    Component.onCompleted: if (media) media.lyricsWanted = true
    Component.onDestruction: if (media) media.lyricsWanted = false

    // MPRIS doesn't push position updates; poll while visible
    Timer {
        interval: root.media && root.media.playing ? 250 : 1000
        running: root.visible && root.hasPlayer
        repeat: true
        triggeredOnStart: true
        onTriggered: root.position = root.media.position()
    }

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 14

    // ── Cover + track info ──────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 16

        ClippingRectangle {
            implicitWidth: 128
            implicitHeight: 128
            radius: 16
            color: root.theme.surfaceAlt

            Image {
                id: cover
                anchors.fill: parent
                source: root.media ? root.media.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
            }
            Text {
                anchors.centerIn: parent
                visible: cover.status !== Image.Ready
                text: "music_note"
                color: root.theme.inactive
                font { family: "Material Symbols Outlined"; pixelSize: 44 }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            // Source pill + lyrics toggle
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 4

                Rectangle {
                    visible: root.hasPlayer
                    implicitHeight: 22
                    implicitWidth: sourceRow.implicitWidth + 18
                    radius: 11
                    color: root.theme.surfaceAlt
                    Row {
                        id: sourceRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.media && root.media.identity.toLowerCase().includes("spotify") ? "󰓇" : "󰎆"
                            color: root.theme.success
                            font { family: root.theme.iconFont; pixelSize: 12 }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.media ? root.media.identity : ""
                            color: root.theme.fg
                            font { family: root.theme.font; pixelSize: 11; bold: true }
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    implicitWidth: 30
                    implicitHeight: 30
                    radius: 15
                    visible: root.hasPlayer
                    color: root.media && root.media.lyricsOpen ? root.theme.accent
                         : lyricsMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text {
                        anchors.centerIn: parent
                        text: "lyrics"
                        color: root.media && root.media.lyricsOpen ? root.theme.bg : root.theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 18 }
                    }
                    MouseArea {
                        id: lyricsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.media.lyricsOpen = !root.media.lyricsOpen;
                            if (root.media.lyricsOpen) root.media.updateLyricIndex();
                        }
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: root.media && root.media.title !== "" ? root.media.title : "Nothing playing"
                color: root.theme.fg0
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                font { family: root.theme.font; pixelSize: 18; bold: true }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.media ? root.media.artist : ""
                color: root.theme.accent
                elide: Text.ElideRight
                font { family: root.theme.font; pixelSize: 13; weight: Font.Medium }
            }
        }
    }

    // ── Seek bar: hover to thicken, click or drag to seek ──────
    ColumnLayout {
        Layout.fillWidth: true
        visible: root.length > 0
        spacing: 4

        Item {
            Layout.fillWidth: true
            implicitHeight: 14

            Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: seekMouse.containsMouse || root.dragging ? 8 : 5
                radius: height / 2
                color: root.theme.surfaceAlt
                Behavior on height { NumberAnimation { duration: 120 } }

                Rectangle {
                    width: Math.max(parent.height, parent.width * root.shownFrac)
                    height: parent.height
                    radius: parent.radius
                    color: root.theme.accent
                    Behavior on width {
                        enabled: !root.dragging
                        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                    }
                }
            }
            MouseArea {
                id: seekMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: !!(root.media && root.media.player && root.media.player.canSeek)
                function frac(x) { return Math.max(0, Math.min(1, x / width)); }
                onPressed: e => { root.dragFrac = frac(e.x); root.dragging = true; }
                onPositionChanged: e => { if (pressed) root.dragFrac = frac(e.x); }
                onReleased: {
                    root.media.seek(root.dragFrac * root.length);
                    root.position = root.dragFrac * root.length;
                    root.dragging = false;
                    root.media.updateLyricIndex();
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.time(root.dragging ? root.dragFrac * root.length : root.position)
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
            }
            Item { Layout.fillWidth: true }
            Text {
                text: root.time(root.length)
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
            }
        }
    }

    // ── Controls: shuffle · prev · play · next · repeat ────────
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8

        SmallToggle {
            theme: root.theme
            icon: "shuffle"
            lit: !!(root.media && root.media.shuffle)
            enabled: !!(root.media && root.media.player && root.media.player.shuffleSupported)
            onClicked: root.media.toggleShuffle()
        }
        Item { Layout.fillWidth: true }
        Row {
            spacing: 16
            IconButton { anchors.verticalCenter: parent.verticalCenter; theme: root.theme; icon: "skip_previous"; size: 44; onClicked: root.media.previous() }
            IconButton {
                theme: root.theme
                filled: true
                size: 58
                icon: root.media && root.media.playing ? "pause" : "play_arrow"
                onClicked: root.media.toggle()
            }
            IconButton { anchors.verticalCenter: parent.verticalCenter; theme: root.theme; icon: "skip_next"; size: 44; onClicked: root.media.next() }
        }
        Item { Layout.fillWidth: true }
        SmallToggle {
            theme: root.theme
            readonly property int loop: root.media ? root.media.loop : MprisLoopState.None
            icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
            lit: loop !== MprisLoopState.None
            enabled: !!(root.media && root.media.player && root.media.player.loopSupported)
            onClicked: root.media.cycleLoop()
        }
    }

    // ── Lyrics, or a large visualiser when they're hidden ──────
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 2
        color: "transparent"
        clip: true

        readonly property bool showLyrics: !!(root.media && root.media.lyricsOpen)

        // Lyrics
        ListView {
            id: lyricsList
            anchors { fill: parent; topMargin: 4; bottomMargin: 4 }
            visible: parent.showLyrics && root.media.hasLyrics
            model: root.media ? root.media.lyricLines : []
            interactive: false
            spacing: 10
            // keep the current line in the middle, scrolling smoothly between lines
            currentIndex: Math.max(0, root.media ? root.media.lyricIndex : 0)
            highlight: Item {}
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: height / 2 - 14
            preferredHighlightEnd: height / 2 + 14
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
                opacity: isCurrent ? 1 : Math.max(0.18, 0.6 - Math.abs(index - cur) * 0.12)
                scale: isCurrent ? 1.0 : 0.94
                font { family: root.theme.font; pixelSize: 15; bold: isCurrent }
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Behavior on color { ColorAnimation { duration: 220 } }
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                // click a line to jump the song there
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.media.seek(modelData.t); root.position = modelData.t; root.media.updateLyricIndex(); }
                }
            }
        }

        // Soft fade at the top and bottom of the lyrics
        Rectangle {
            visible: lyricsList.visible
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 36
            gradient: Gradient {
                GradientStop { position: 0; color: root.theme.bg }
                GradientStop { position: 1; color: Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, 0) }
            }
        }
        Rectangle {
            visible: lyricsList.visible
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 36
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, 0) }
                GradientStop { position: 1; color: root.theme.bg }
            }
        }

        // No lyrics / still looking
        Column {
            anchors.centerIn: parent
            spacing: 6
            visible: parent.showLyrics && !root.media.hasLyrics
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "lyrics"
                color: root.theme.inactive
                font { family: "Material Symbols Outlined"; pixelSize: 30 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: !root.hasPlayer ? "Nothing playing"
                    : root.media.lyricsLoading ? "Finding lyrics…" : "No synced lyrics for this song"
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 12 }
            }
        }

        // Visualiser when lyrics are hidden: thin Cava bars mirrored both ways:
        // up and down from the centre line, and left and right from the
        // middle (bass in the middle, higher bands towards the ends)
        Item {
            id: viz
            anchors { fill: parent; topMargin: 12; bottomMargin: 12 }
            visible: !parent.showLyrics

            readonly property var levels: root.media ? root.media.levels : []
            readonly property bool live: !!(root.media && root.media.playing && root.media.audible)
            readonly property int count: 49          // odd: one middle bar
            readonly property real gap: 3
            readonly property real barW: (width - gap * (count - 1)) / count

            function level(i) {
                const v = levels;
                if (!live || !v || v.length === 0) return 0;
                const c = (count - 1) / 2;
                const d = Math.abs(i - c) / c;           // 0 middle .. 1 ends
                const p = d * (v.length - 1);
                const a = Math.floor(p), b = Math.min(a + 1, v.length - 1), f = p - a;
                return Math.max(0, Math.min(1, (v[a] * (1 - f) + v[b] * f) / 100 * (1 - 0.3 * d)));
            }

            Repeater {
                model: viz.count
                Rectangle {
                    required property int index
                    readonly property real v: viz.level(index)
                    x: index * (viz.barW + viz.gap)
                    width: viz.barW
                    height: Math.max(viz.barW, v * viz.height)
                    anchors.verticalCenter: parent.verticalCenter
                    radius: width / 2
                    color: root.theme.accent
                    opacity: 0.35 + v * 0.65
                    Behavior on height { NumberAnimation { duration: 80 } }
                }
            }
        }
    }

    // Small round toggle for shuffle / repeat
    component SmallToggle: Rectangle {
        id: st
        property var theme
        property string icon
        property bool lit: false
        signal clicked()
        implicitWidth: 36
        implicitHeight: 36
        radius: 18
        opacity: enabled ? 1 : 0.35
        color: stMouse.containsMouse ? st.theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: st.icon
            color: st.lit ? st.theme.accent : st.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 20 }
        }
        // Dot under the icon while it's on
        Rectangle {
            width: 4; height: 4; radius: 2
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
            color: st.theme.accent
            opacity: st.lit ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        MouseArea {
            id: stMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: st.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: st.clicked()
        }
    }
}
