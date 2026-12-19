// components/IslandPanel.qml
// Holder for a panel that opens inside the island. Put the panel inside it
// with anchors.fill: parent:
//
//   LocalComponents.IslandPanel {
//       open: root.networkVisible
//       LocalComponents.NetworkModule { anchors.fill: parent; theme: root.theme }
//   }
//
// It shows while `open`, sits `margins` in from the island's edge, and
// fades out (and stops taking input) while a toast or OSD owns the island;
// the panel keeps its state and fades back afterwards.
import QtQuick

Item {
    id: panel

    property bool open: false
    property int margins: 14
    // `root` is shell.qml's root, found by id like the other components do
    property bool covered: root.osdMode !== ""

    anchors.fill: parent
    anchors.margins: margins
    visible: open
    opacity: covered ? 0 : 1
    enabled: !covered
    Behavior on opacity {
        NumberAnimation {
            duration: 150
        }
    }
}
