// cards/RingButton.qml
// Outlined round icon button (Calendar page); `lit` gives it a solid ring.
import QtQuick

Rectangle {
    id: rb
    property var theme
    property string icon
    property bool lit: false
    signal clicked()
    implicitWidth: 30
    implicitHeight: 30
    radius: 15
    color: rbMouse.containsMouse ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18) : "transparent"
    border { width: 1.5; color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, rb.lit ? 1 : 0.5) }
    Behavior on color { ColorAnimation { duration: 120 } }
    Text {
        anchors.centerIn: parent
        text: rb.icon
        color: rb.theme.accent
        font { family: "Material Symbols Outlined"; pixelSize: 17 }
    }
    MouseArea {
        id: rbMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: rb.clicked()
    }
}
