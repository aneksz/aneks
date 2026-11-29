// cards/Meter.qml
// Label, value and a thin bar: one line of the system card.
import QtQuick

Column {
    id: root
    property var theme
    property string icon
    property string label
    property string value: ""
    property real fraction: 0          // 0-1, NaN/negative hides the bar
    property color tone: fraction >= 0.85 ? theme.error : theme.accent

    spacing: 6
    width: parent ? parent.width : 260

    Item {
        width: parent.width
        height: 18
        Row {
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: root.icon
                color: root.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 16 }
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: root.label
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: root.value
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
        }
    }

    Rectangle {
        visible: root.fraction >= 0
        width: parent.width
        height: 6
        radius: 3
        color: root.theme.surfaceAlt
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.fraction))
            height: parent.height
            radius: 3
            color: root.tone
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }
    }
}
