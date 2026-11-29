// modules/Tray.qml
// System tray stacked vertically. Left-click activates, right-click opens
// the app's own menu next to the bar.
import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Item {
    id: root

    property var theme
    property var window                  // the bar's PanelWindow, for menus

    visible: SystemTray.items.values.length > 0
    implicitWidth: 38
    implicitHeight: visible ? column.implicitHeight + 12 : 0

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.theme.surfaceAlt
        opacity: 0.6
    }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: SystemTray.items

            Item {
                required property var modelData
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
                    onClicked: e => {
                        if (e.button === Qt.RightButton || (modelData.onlyMenu && modelData.hasMenu)) {
                            const p = mapToItem(null, width + 10, 0);
                            modelData.display(root.window, p.x, p.y);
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
