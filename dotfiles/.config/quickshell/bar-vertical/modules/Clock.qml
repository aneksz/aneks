// modules/Clock.qml
// Time stacked for a vertical bar: hours over minutes, date underneath.
import QtQuick
import Quickshell

Item {
    id: root

    property var theme
    property bool active: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    implicitWidth: 38
    implicitHeight: column.implicitHeight + 14

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.active ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
             : mouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: -2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "hh")
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 16; weight: Font.Bold; features: { "tnum": 1 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "mm")
            color: root.theme.accent
            font { family: root.theme.font; pixelSize: 16; weight: Font.Bold; features: { "tnum": 1 } }
        }
        Item { width: 1; height: 5 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dd")
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 10; weight: Font.DemiBold; features: { "tnum": 1 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "MMM").toUpperCase()
            color: root.theme.inactive
            font { family: root.theme.font; pixelSize: 8; weight: Font.Bold; letterSpacing: 0.5 }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
