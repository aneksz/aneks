// Stand-in for Omarchy's qs.Ui Button (Meowarchy cat, meow/): the pet card's
// care buttons (Refill food, Pet, Treat, Laser).
import QtQuick
import "../Commons" as Commons

Rectangle {
    id: root
    property string text: ""
    property string tooltipText: ""
    property bool selected: false
    property real fontSize: 12
    property color foreground: Commons.Color.popups.text
    property color background: Qt.alpha(foreground, 0.09)
    property bool focusable: false
    signal clicked()

    activeFocusOnTab: focusable
    radius: height / 2
    color: selected ? Commons.Color.accent : mouse.containsMouse ? Qt.alpha(foreground, 0.16) : background
    border.width: activeFocus ? 1 : 0
    border.color: Commons.Color.accent
    scale: mouse.pressed ? 0.96 : 1
    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 90 } }
    Keys.onReturnPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    Text {
        anchors.centerIn: parent
        width: parent.width - 12
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.text
        color: root.selected ? Commons.Color.background : root.foreground
        font { family: Commons.Style.font.family; pixelSize: root.fontSize; bold: true }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
