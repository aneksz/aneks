// Stand-in for Omarchy's qs.Ui WidgetButton (Meowarchy cat, meow/):
// an invisible click area that reports which mouse button was pressed.
import QtQuick

Item {
    id: root
    property var bar
    property bool labelVisible: false
    property bool hasVisualContent: false
    property string tooltipText: ""
    signal pressed(int button)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.pressed(mouse.button)
    }
}
