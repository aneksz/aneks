// modules/Tray.qml
// System tray stacked vertically. Hover an icon to peek at the app's menu
// (it grows out of the bar, drawn in the theme), right-click to pin it,
// left-click activates the app, middle-click is its secondary action.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Item {
    id: root

    property var theme
    property var window                  // the bar's PanelWindow
    property var morph                   // CardMorph: menus grow out of the bar
    property bool horizontal: false

    property bool allowed: true          // the Bar tab can switch it off
    visible: allowed && SystemTray.items.values.length > 0
    implicitWidth: horizontal ? (visible ? column.implicitWidth + 12 : 0) : 38
    implicitHeight: horizontal ? 38 : (visible ? column.implicitHeight + 12 : 0)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.theme.surfaceAlt
        opacity: 0.6
    }

    Line {
        id: column
        horizontal: root.horizontal
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: SystemTray.items

            Item {
                id: trayIcon
                required property var modelData
                readonly property bool hovered: trayMouse.containsMouse
                width: 26
                height: 26

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: trayMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 16
                    source: {
                        // Some apps hand over "name?path=dir"; split it into a real file path
                        const icon = modelData.icon || "";
                        if (icon.includes("?path=")) {
                            const [name, path] = icon.split("?path=");
                            return "file://" + path + "/" + name.slice(name.lastIndexOf("/") + 1);
                        }
                        return icon;
                    }
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: {
                        if (!root.morph || !modelData.hasMenu)
                            return;
                        containsMouse ? root.morph.hoverIn("tray", trayIcon, modelData) : root.morph.hoverOut(trayIcon);
                    }
                    onClicked: e => {
                        if (e.button === Qt.RightButton || (modelData.onlyMenu && modelData.hasMenu)) {
                            if (root.morph && modelData.hasMenu)
                                root.morph.toggle("tray", trayIcon, modelData);
                        } else if (e.button === Qt.MiddleButton) {
                            modelData.secondaryActivate();
                        } else {
                            modelData.activate();
                        }
                    }
                }
            }
        }
    }
}
