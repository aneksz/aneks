// cards/Header.qml
// Title row shared by every card: tinted icon, title, subtitle, optional
// extra controls on the right (assign them to `extras`).
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property var theme
    property string icon
    property string title
    property string subtitle: ""
    property color tone: theme.accent
    property alias extras: extraRow.data   // e.g. extras: [ Toggle { ... } ]

    spacing: 12

    Rectangle {
        implicitWidth: 36
        implicitHeight: 36
        radius: 18
        color: Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.16)
        Text {
            anchors.centerIn: parent
            text: root.icon
            color: root.tone
            font { family: "Material Symbols Outlined"; pixelSize: 20 }
        }
    }

    ColumnLayout {
        spacing: 0
        Layout.fillWidth: true
        Text {
            text: root.title
            color: root.theme.fg
            elide: Text.ElideRight
            Layout.fillWidth: true
            font { family: root.theme.font; pixelSize: 16; bold: true }
        }
        Text {
            visible: root.subtitle !== ""
            text: root.subtitle
            color: root.theme.fg1
            elide: Text.ElideRight
            Layout.fillWidth: true
            font { family: root.theme.font; pixelSize: 12 }
        }
    }

    Row {
        id: extraRow
        spacing: 6
        Layout.alignment: Qt.AlignVCenter
    }
}
