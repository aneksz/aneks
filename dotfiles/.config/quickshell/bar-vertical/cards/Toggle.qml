// cards/Toggle.qml
// On/off switch.
import QtQuick

Rectangle {
    id: root
    property var theme
    property bool checked: false
    signal toggled()

    width: 40
    height: 22
    radius: 11
    color: checked ? theme.accent : theme.surfaceAlt
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        width: 16
        height: 16
        radius: 8
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? root.theme.bg : root.theme.fg1
        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
