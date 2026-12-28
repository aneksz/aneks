// cards/IconButton.qml
// Round icon button; `filled` gives it the accent background.
import QtQuick

Rectangle {
    id: root
    property var theme
    property string icon
    property bool filled: false
    property color fillColor: theme.accent    // the filled background (the media card's play button: the cover's colour)
    property int size: 34
    signal clicked()

    width: size
    height: size
    radius: size / 2
    color: filled ? (mouse.containsMouse ? Qt.lighter(fillColor, 1.1) : fillColor)
         : mouse.containsMouse ? Qt.lighter(theme.surfaceAlt, 1.3) : theme.surfaceAlt
    scale: mouse.pressed ? 0.92 : 1.0
    Behavior on color { ColorAnimation { duration: 300 } }
    Behavior on scale { NumberAnimation { duration: 90 } }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.filled ? root.theme.bg : root.theme.fg
        font { family: "Material Symbols Outlined"; pixelSize: Math.round(root.size * 0.55) }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
