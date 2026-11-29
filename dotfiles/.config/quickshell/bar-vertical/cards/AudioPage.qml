// cards/AudioPage.qml
// The control centre's Audio tab: master volume, output picker, microphone,
// and a volume slider for every app that's playing sound.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    property var theme
    property int pageHeight: 520

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var nodes: Pipewire.nodes.values
    readonly property var outputs: nodes.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var inputs: nodes.filter(n => !n.isSink && !n.isStream && n.audio)
    // Every program stream; bound by the tracker so their properties fill in
    readonly property var streams: nodes.filter(n => n.isStream && n.audio)
    PwObjectTracker { objects: [root.sink, root.source].concat(root.outputs, root.inputs, root.streams).filter(n => n) }

    // Apps actually playing sound: playback streams only (no recorders such as
    // Cava), merged per app so e.g. several Firefox tabs share one slider.
    readonly property var hiddenApps: ["cava", "pavucontrol", "quickshell"]
    readonly property var apps: {
        const groups = {};
        const order = [];
        for (const n of streams) {
            const props = n.properties || {};
            if (props["media.class"] !== "Stream/Output/Audio") continue;
            const name = props["application.name"] || label(n);
            if (!name || hiddenApps.includes(name.toLowerCase())) continue;
            if (!groups[name]) { groups[name] = { name: name, icon: props["application.icon-name"] || props["application.process.binary"] || name.toLowerCase(), title: "", nodes: [] }; order.push(name); }
            groups[name].nodes.push(n);
            if (!groups[name].title) groups[name].title = props["media.name"] || "";
        }
        return order.map(k => groups[k]);
    }
    function groupVolume(g) { return g.nodes.length && g.nodes[0].audio ? g.nodes[0].audio.volume : 0; }
    function groupMuted(g) { return g.nodes.length > 0 && g.nodes.every(n => n.audio && n.audio.muted); }

    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true

    function label(node) { return node ? (node.description || node.nickname || node.name) : ""; }
    function prop(node, key) { return node && node.properties ? (node.properties[key] || "") : ""; }
    function appName(node) { return prop(node, "application.name") || label(node); }
    function setVol(node, v) { if (node && node.audio) node.audio.volume = Math.max(0, Math.min(1, v)); }
    function toggleMute(node) { if (node && node.audio) node.audio.muted = !node.audio.muted; }
    function outputIcon(node) {
        const n = label(node).toLowerCase();
        return n.includes("homepod") || n.includes("airplay") || n.includes("speaker") || n.includes("room") || n.includes("study") ? "speaker"
             : n.includes("headphone") || n.includes("headset") ? "headphones"
             : n.includes("hdmi") || n.includes("displayport") ? "tv" : "volume_up";
    }

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 12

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
                onClicked: root.toggleMute(root.sink)
            }
        ]
    }

    Slider {
        theme: root.theme
        Layout.fillWidth: true
        value: root.volume
        dim: root.muted
        big: true
        onMoved: v => root.setVol(root.sink, v)
    }

    // ── Output ──────────────────────────────────────────────────
    SectionLabel { theme: root.theme; text: "Output" }
    Column {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: root.outputs
            DeviceRow {
                required property var modelData
                theme: root.theme
                width: parent.width
                icon: root.outputIcon(modelData)
                text: root.label(modelData)
                current: root.sink !== null && modelData.id === root.sink.id
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }

    // ── Microphone ──────────────────────────────────────────────
    SectionLabel { theme: root.theme; text: "Microphone"; visible: root.source !== null }
    RowLayout {
        Layout.fillWidth: true
        visible: root.source !== null
        spacing: 10
        readonly property bool micMuted: !!(root.source && root.source.audio && root.source.audio.muted)
        IconButton {
            theme: root.theme
            size: 32
            icon: parent.micMuted ? "mic_off" : "mic"
            onClicked: root.toggleMute(root.source)
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                Layout.fillWidth: true
                text: root.label(root.source)
                color: root.theme.fg
                elide: Text.ElideRight
                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
            }
            Slider {
                theme: root.theme
                Layout.fillWidth: true
                value: root.source && root.source.audio ? root.source.audio.volume : 0
                dim: parent.parent.micMuted
                onMoved: v => root.setVol(root.source, v)
            }
        }
        Text {
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
            text: root.source && root.source.audio ? Math.round(root.source.audio.volume * 100) + "%" : ""
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
        }
    }
    // Pick another microphone, only when there's more than one
    Flow {
        Layout.fillWidth: true
        visible: root.inputs.length > 1
        spacing: 6
        Repeater {
            model: root.inputs
            Rectangle {
                required property var modelData
                readonly property bool current: root.source !== null && modelData.id === root.source.id
                width: Math.min(chipText.implicitWidth + 20, 190)
                height: 26
                radius: 13
                color: current ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
                     : chipMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                border { width: 1; color: current ? root.theme.accent : root.theme.surfaceAlt }
                Text {
                    id: chipText
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 170)
                    elide: Text.ElideRight
                    text: root.label(modelData)
                    color: parent.current ? root.theme.accent : root.theme.fg1
                    font { family: root.theme.font; pixelSize: 11 }
                }
                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Pipewire.preferredDefaultAudioSource = modelData
                }
            }
        }
    }

    // ── Apps ────────────────────────────────────────────────────
    SectionLabel { theme: root.theme; text: "Apps" }
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            visible: root.apps.length === 0
            text: "No apps are playing sound"
            color: root.theme.inactive
            font { family: root.theme.font; pixelSize: 12 }
        }

        ListView {
            anchors.fill: parent
            clip: true
            spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: root.apps

            delegate: Rectangle {
                id: app
                required property var modelData          // { name, icon, title, nodes }
                readonly property bool appMuted: root.groupMuted(modelData)
                readonly property real appVolume: root.groupVolume(modelData)
                readonly property string iconPath: Quickshell.iconPath(modelData.icon, true)
                width: ListView.view.width
                height: 58
                radius: 12
                color: root.theme.surfaceAlt

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 12

                    Item {
                        implicitWidth: 28
                        implicitHeight: 28
                        IconImage {
                            anchors.fill: parent
                            visible: app.iconPath !== ""
                            source: app.iconPath
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: app.iconPath === ""
                            text: "graphic_eq"
                            color: root.theme.accent
                            font { family: "Material Symbols Outlined"; pixelSize: 22 }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                text: app.modelData.name
                                color: root.theme.fg
                                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: app.modelData.title !== app.modelData.name ? app.modelData.title : ""
                                color: root.theme.fg1
                                elide: Text.ElideRight
                                font { family: root.theme.font; pixelSize: 11 }
                            }
                            Text {
                                text: Math.round(app.appVolume * 100) + "%"
                                color: root.theme.fg1
                                font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                            }
                        }
                        Slider {
                            theme: root.theme
                            Layout.fillWidth: true
                            value: app.appVolume
                            dim: app.appMuted
                            onMoved: v => app.modelData.nodes.forEach(n => root.setVol(n, v))
                        }
                    }
                    Rectangle {
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: muteMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: app.appMuted ? "volume_off" : "volume_up"
                            color: app.appMuted ? root.theme.inactive : root.theme.fg1
                            font { family: "Material Symbols Outlined"; pixelSize: 17 }
                        }
                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const m = !app.appMuted;
                                app.modelData.nodes.forEach(n => { if (n.audio) n.audio.muted = m; });
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Pieces ──────────────────────────────────────────────────
    component SectionLabel: Text {
        property var theme
        Layout.topMargin: 4
        color: theme.inactive
        font { family: theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.5 }
    }

    // Click or drag to set, scroll for 5% steps
    component Slider: Item {
        id: sl
        property var theme
        property real value: 0
        property bool dim: false
        property bool big: false
        signal moved(real v)
        implicitHeight: big ? 22 : 14

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: sl.big ? 8 : 5
            radius: height / 2
            color: sl.big ? sl.theme.surfaceAlt : Qt.lighter(sl.theme.surfaceAlt, 1.35)
            Rectangle {
                width: Math.max(parent.height, parent.width * Math.min(1, sl.value))
                height: parent.height
                radius: parent.radius
                color: sl.dim ? sl.theme.inactive : sl.theme.accent
            }
        }
        Rectangle {
            visible: sl.big || slMouse.containsMouse || slMouse.pressed
            width: sl.big ? 18 : 12
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: (parent.width - width) * Math.min(1, sl.value)
            color: sl.theme.fg
        }
        MouseArea {
            id: slMouse
            anchors.fill: parent
            anchors.topMargin: -4
            anchors.bottomMargin: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: e => sl.moved(e.x / width)
            onPositionChanged: e => { if (pressed) sl.moved(e.x / width); }
            onWheel: e => sl.moved(sl.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))
        }
    }

    component DeviceRow: Rectangle {
        id: dr
        property var theme
        property string icon
        property string text
        property bool current: false
        signal clicked()
        height: 38
        radius: 10
        color: current ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.16)
             : drMouse.containsMouse ? theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 10
            Text {
                text: dr.icon
                color: dr.current ? dr.theme.accent : dr.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 18 }
            }
            Text {
                Layout.fillWidth: true
                text: dr.text
                color: dr.theme.fg
                elide: Text.ElideRight
                font { family: dr.theme.font; pixelSize: 12; weight: dr.current ? Font.DemiBold : Font.Normal }
            }
            Text {
                visible: dr.current
                text: "check"
                color: dr.theme.accent
                font { family: "Material Symbols Outlined"; pixelSize: 18 }
            }
        }
        MouseArea {
            id: drMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: dr.clicked()
        }
    }
}
