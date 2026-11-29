// modules/VerticalText.qml
// Text turned on its side (read bottom to top), cut short with … past maxLength.
import QtQuick

Item {
    id: root
    property var theme
    property string text
    property color color: theme.fg1
    property int pixelSize: 11
    property int maxLength: 150

    implicitWidth: label.font.pixelSize + 4
    implicitHeight: text === "" ? 0 : Math.min(metrics.advanceWidth + 2, maxLength)

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Text {
        id: label
        anchors.centerIn: parent
        width: root.implicitHeight
        rotation: -90
        text: root.text
        color: root.color
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        font { family: root.theme.font; pixelSize: root.pixelSize; weight: Font.DemiBold }
    }
}
