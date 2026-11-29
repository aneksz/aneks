// cards/OsdCard.qml
// Small read-only card for the volume and Caps Lock pop-ups: an icon, a
// label and (for volume) a level bar. It grows out of the bar for a moment
// and shrinks back by itself.
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property var theme
    property string icon
    property string label
    property real level: -1              // 0-1 shows a bar; negative hides it
    property bool lit: true              // dims everything when false (muted / caps off)

    spacing: 12
    width: level >= 0 ? 250 : implicitWidth

    Rectangle {
        implicitWidth: 34
        implicitHeight: 34
        radius: 17
        color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, root.lit ? 0.18 : 0.06)
        Behavior on color { ColorAnimation { duration: 150 } }
        Text {
            anchors.centerIn: parent
            text: root.icon
            color: root.lit ? root.theme.accent : root.theme.inactive
            font { family: "Material Symbols Outlined"; pixelSize: 19 }
        }
    }

    Rectangle {
        visible: root.level >= 0
        Layout.fillWidth: true
        implicitHeight: 6
        radius: 3
        color: root.theme.surfaceAlt
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.level))
            height: parent.height
            radius: 3
            color: root.lit ? root.theme.accent : root.theme.inactive
            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    Text {
        text: root.label
        color: root.lit ? root.theme.fg : root.theme.fg1
        Layout.minimumWidth: root.level >= 0 ? 34 : 0
        horizontalAlignment: Text.AlignRight
        font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
    }
}
