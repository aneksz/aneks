// cards/NowPlayingCard.qml
// The song-change pop-up: grows out of the media section for a few seconds
// when Spotify moves to a new track (instead of a toast at the top).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

RowLayout {
    id: root
    property var theme
    property var media                   // services/Media.qml

    spacing: 12
    width: 300

    ClippingRectangle {
        implicitWidth: 48
        implicitHeight: 48
        radius: 10
        color: root.theme.surfaceAlt
        Image {
            id: art
            anchors.fill: parent
            source: root.media ? root.media.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }
        Text {
            anchors.centerIn: parent
            visible: art.status !== Image.Ready
            text: "music_note"
            color: root.theme.accent
            font { family: "Material Symbols Outlined"; pixelSize: 22 }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text {
            Layout.fillWidth: true
            text: root.media && root.media.title !== "" ? root.media.title : "Now playing"
            color: root.theme.fg
            elide: Text.ElideRight
            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
        }
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.media ? root.media.artist : ""
            color: root.theme.fg1
            elide: Text.ElideRight
            font { family: root.theme.font; pixelSize: 11 }
        }
    }
}
