// cards/VolumeCard.qml
// Volume slider, mute, and the output to use (HomePods, headphones, ...).
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    property var theme

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    PwObjectTracker { objects: [root.sink].concat(root.outputs) }

    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true

    function setVolume(v) {
        if (sink && sink.audio)
            sink.audio.volume = Math.max(0, Math.min(1, v));
    }
    function label(node) { return node.description || node.nickname || node.name; }

    spacing: 14
    width: 320

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.muted ? "volume_off" : "volume_up"
        tone: root.muted ? root.theme.inactive : root.theme.accent
        title: root.muted ? "Muted" : Math.round(root.volume * 100) + "%"
        subtitle: root.sink ? root.label(root.sink) : "No output"
        extras: [
            IconButton {
                theme: root.theme
                size: 30
                icon: root.muted ? "volume_up" : "volume_off"
                onClicked: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.muted
            }
        ]
    }

    // Slider: click or drag on the track, scroll for 5% steps
    Item {
        Layout.fillWidth: true
        implicitHeight: 22

        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 8
            radius: 4
            color: root.theme.surfaceAlt

            Rectangle {
                width: parent.width * Math.min(1, root.volume)
                height: parent.height
                radius: 4
                color: root.muted ? root.theme.inactive : root.theme.accent
            }
        }
        Rectangle {
            width: 18
            height: 18
            radius: 9
            anchors.verticalCenter: parent.verticalCenter
            x: (parent.width - width) * Math.min(1, root.volume)
            color: root.theme.fg
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: e => root.setVolume(e.x / width)
            onPositionChanged: e => { if (pressed) root.setVolume(e.x / width); }
            onWheel: e => root.setVolume(root.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    Text {
        text: "Output"
        color: root.theme.inactive
        font { family: root.theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.5 }
    }

    Column {
        Layout.fillWidth: true
        spacing: 4

        Repeater {
            model: root.outputs

            Rectangle {
                required property var modelData
                readonly property bool current: root.sink && modelData.id === root.sink.id
                width: parent.width
                height: 38
                radius: 10
                color: current ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.16)
                     : outMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 10
                    Text {
                        text: {
                            const n = root.label(modelData).toLowerCase();
                            return n.includes("homepod") || n.includes("airplay") || n.includes("speaker") ? "speaker"
                                 : n.includes("headphone") || n.includes("headset") ? "headphones"
                                 : n.includes("hdmi") || n.includes("displayport") ? "tv" : "volume_up";
                        }
                        color: parent.parent.current ? root.theme.accent : root.theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 18 }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.label(modelData)
                        color: root.theme.fg
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 12; weight: parent.parent.current ? Font.DemiBold : Font.Normal }
                    }
                    Text {
                        visible: parent.parent.current
                        text: "check"
                        color: root.theme.accent
                        font { family: "Material Symbols Outlined"; pixelSize: 18 }
                    }
                }
                MouseArea {
                    id: outMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
}
