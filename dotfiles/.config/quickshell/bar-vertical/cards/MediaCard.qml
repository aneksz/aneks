// cards/MediaCard.qml
// Album art, track, progress and controls for the current player.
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

    Row {
        Layout.alignment: Qt.AlignHCenter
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
}
