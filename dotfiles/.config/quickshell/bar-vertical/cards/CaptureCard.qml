// cards/CaptureCard.qml
// Screenshots and screen recording (services/Capture.qml).
//   Screenshot: Screen / Region / Window, an "Edit in Satty" switch and a
//               delay (off, 3 s, 5 s)
//   Record:     Screen / Region / Window, switches for desktop audio and
//               the microphone; while recording, a Stop button with the time
// Picking one closes the card first, so it isn't in the picture.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property var theme
    property var capture
    signal closeRequested()

    width: 360
    spacing: 14

    readonly property color faint: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.07)

    function shot(mode) { root.closeRequested(); capture.screenshot(mode); }
    function rec(mode) { root.closeRequested(); capture.record(mode); }

    Header {
        Layout.fillWidth: true
        theme: root.theme
        icon: root.capture && root.capture.recording ? "radio_button_checked" : "screenshot_region"
        tone: root.capture && root.capture.recording ? root.theme.error : root.theme.accent
        title: "Capture"
        subtitle: root.capture && root.capture.recording ? "Recording · " + root.capture.elapsedText
                : "Screenshots and screen recording"
    }

    // ── Recording in progress: just the stop button ──
    Rectangle {
        Layout.fillWidth: true
        visible: !!root.capture && root.capture.recording
        implicitHeight: 52
        radius: 14
        color: stopMouse.containsMouse ? Qt.lighter(root.theme.error, 1.08) : root.theme.error
        Row {
            anchors.centerIn: parent
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "stop_circle"
                color: root.theme.bg
                font { family: "Material Symbols Outlined"; pixelSize: 22 }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Stop recording · " + (root.capture ? root.capture.elapsedText : "")
                color: root.theme.bg
                font { family: root.theme.font; pixelSize: 14; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
        MouseArea {
            id: stopMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.capture.stop(); root.closeRequested(); }
        }
    }

    // ── Screenshot ──
    Section { label: "Screenshot"; visible: !(root.capture && root.capture.recording) }
    RowLayout {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        spacing: 8
        Tile { icon: "desktop_windows"; text: "Screen"; onClicked: root.shot("screen") }
        Tile { icon: "crop"; text: "Region"; onClicked: root.shot("region") }
        Tile { icon: "select_window"; text: "Window"; onClicked: root.shot("window") }
    }
    OptionRow {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        icon: "draw"
        text: "Edit in Satty"
        hint: "Draw on it, then save or copy"
        checked: !!root.capture && root.capture.edit
        onToggled: root.capture.edit = !root.capture.edit
    }
    RowLayout {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        spacing: 6
        Text {
            Layout.fillWidth: true
            text: "Delay"
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 13 }
        }
        Repeater {
            model: [0, 3, 5]
            Chip {
                required property int modelData
                text: modelData === 0 ? "Off" : modelData + " s"
                selected: !!root.capture && root.capture.delay === modelData
                onClicked: root.capture.delay = modelData
            }
        }
    }

    // ── Record ──
    Section { label: "Record"; visible: !(root.capture && root.capture.recording) }
    RowLayout {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        spacing: 8
        Tile { icon: "screen_record"; text: "Screen"; onClicked: root.rec("screen") }
        Tile { icon: "crop"; text: "Region"; onClicked: root.rec("region") }
        Tile { icon: "select_window"; text: "Window"; onClicked: root.rec("window") }
    }
    OptionRow {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        icon: "volume_up"
        text: "Desktop audio"
        checked: !!root.capture && root.capture.desktopAudio
        onToggled: root.capture.desktopAudio = !root.capture.desktopAudio
    }
    OptionRow {
        Layout.fillWidth: true
        visible: !(root.capture && root.capture.recording)
        icon: "mic"
        text: "Microphone"
        checked: !!root.capture && root.capture.microphone
        onToggled: root.capture.microphone = !root.capture.microphone
    }

    // ── Pieces ──
    component Section: Text {
        property string label
        Layout.topMargin: 2
        text: label
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.6 }
    }

    component Tile: Rectangle {
        id: tile
        property string icon
        property string text
        signal clicked()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 72
        radius: 14
        color: tileMouse.containsMouse ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.16) : root.faint
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: tileMouse.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        Column {
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.icon
                color: tileMouse.containsMouse ? root.theme.accent : root.theme.fg
                font { family: "Material Symbols Outlined"; pixelSize: 24 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.text
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12 }
            }
        }
        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }

    component OptionRow: RowLayout {
        id: opt
        property string icon
        property string text
        property string hint: ""
        property bool checked: false
        signal toggled()
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: opt.icon
            color: root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 18 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: opt.text
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 13 }
            }
            Text {
                Layout.fillWidth: true
                visible: opt.hint !== ""
                text: opt.hint
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 11 }
            }
        }
        Toggle {
            // (a fixed-size switch: give the layout its size, or it gets none)
            Layout.preferredWidth: width
            Layout.preferredHeight: height
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            theme: root.theme
            checked: opt.checked
            onToggled: opt.toggled()
        }
    }

    component Chip: Rectangle {
        id: ch
        property string text
        property bool selected: false
        signal clicked()
        implicitHeight: 28
        implicitWidth: chText.implicitWidth + 22
        radius: 14
        color: selected ? root.theme.accent : chMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12) : root.faint
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: chText
            anchors.centerIn: parent
            text: ch.text
            color: ch.selected ? root.theme.bg : root.theme.fg1
            font { family: root.theme.font; pixelSize: 12; weight: ch.selected ? Font.DemiBold : Font.Normal }
        }
        MouseArea {
            id: chMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ch.clicked()
        }
    }
}
