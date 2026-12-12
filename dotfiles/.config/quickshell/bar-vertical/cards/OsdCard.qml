// cards/OsdCard.qml
// Small read-only card for the volume and Caps Lock pop-ups: an icon, a
// label and (for volume) a level bar. It grows out of the bar for a moment
// and shrinks back by itself.
//
// Both are narrow upright cards. With a level (volume): the value on top, a
// vertical bar filling from the bottom, the icon underneath. Without one
// (Caps Lock): the icon, then the label one word per line, the last word
// ("on"/"off") larger in the accent ("Caps Lock on" -> CAPS / LOCK / ON).
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var theme
    property string icon
    property string label
    property real level: -1              // 0-1 shows a bar; negative hides it
    property bool lit: true              // dims everything when false (muted / caps off)

    readonly property bool upright: level >= 0
    readonly property real clamped: Math.max(0, Math.min(1, level))

    // "Caps Lock on" -> "Caps Lock" and "on"
    readonly property int split: label.lastIndexOf(" ")
    readonly property string labelHead: split > 0 ? label.slice(0, split) : ""
    readonly property string labelTail: split > 0 ? label.slice(split + 1) : label

    implicitWidth: upright ? column.implicitWidth : stack.implicitWidth
    implicitHeight: upright ? column.implicitHeight : stack.implicitHeight
    width: implicitWidth
    height: implicitHeight

    component IconBadge: Rectangle {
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

    // ── Volume: upright ──
    ColumnLayout {
        id: column
        visible: root.upright
        spacing: 10

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.minimumWidth: 34
            horizontalAlignment: Text.AlignHCenter
            text: root.label
            color: root.lit ? root.theme.fg : root.theme.fg1
            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
        }

        // Level bar, filling upwards
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 6
            implicitHeight: 140
            radius: 3
            color: root.theme.surfaceAlt
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * root.clamped
                radius: 3
                color: root.lit ? root.theme.accent : root.theme.inactive
                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }

        IconBadge { Layout.alignment: Qt.AlignHCenter }
    }

    // ── Caps Lock: icon over the label, a word per line ──
    ColumnLayout {
        id: stack
        visible: !root.upright
        spacing: 8

        IconBadge { Layout.alignment: Qt.AlignHCenter }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 1
            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: root.labelHead !== ""
                // one word per line, to keep the card as narrow as the badge
                text: root.labelHead.toUpperCase().replace(/ /g, "\n")
                horizontalAlignment: Text.AlignHCenter
                lineHeight: 1.1
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 9; weight: Font.DemiBold; letterSpacing: 1 }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.labelTail.toUpperCase()
                color: root.lit ? root.theme.accent : root.theme.fg1
                font { family: root.theme.font; pixelSize: 14; weight: Font.Bold; letterSpacing: 1 }
            }
        }
    }
}
