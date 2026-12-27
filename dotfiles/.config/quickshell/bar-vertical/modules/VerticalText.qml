// modules/VerticalText.qml
// Text turned on its side (read bottom to top), cut short with … past maxLength.
// With `horizontal` (top bar) it lies flat instead.
import QtQuick

Item {
    id: root
    property var theme
    property string text
    property color color: theme.fg1
    property int pixelSize: 14
    property int maxLength: 150
    property bool horizontal: false

    readonly property real length: text === "" ? 0 : Math.min(metrics.advanceWidth + 2, maxLength)
    implicitWidth: horizontal ? length : label.font.pixelSize + 4
    implicitHeight: horizontal ? label.font.pixelSize + 4 : length

    TextMetrics {
        id: metrics
        font: label.font
        text: root.text
    }

    Text {
        id: label
        anchors.centerIn: parent
        width: root.length
        rotation: root.horizontal ? 0 : -90
        text: root.text
        color: root.color
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        font {
            family: root.theme.font
            pixelSize: root.pixelSize
            weight: Font.DemiBold
        }
    }
}
