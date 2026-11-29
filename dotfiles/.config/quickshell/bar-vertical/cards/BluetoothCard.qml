// cards/BluetoothCard.qml
// Adapter on/off and the paired devices; click a device to connect or
// disconnect it. Battery levels show where the device reports them.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

ColumnLayout {
    id: root
    property var theme

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter ? adapter.enabled : false
    readonly property var devices: Bluetooth.devices.values
        .filter(d => d.paired || d.connected)
        .sort((a, b) => (b.connected - a.connected) || (a.name || "").localeCompare(b.name || ""))
    readonly property int connectedCount: devices.filter(d => d.connected).length

    spacing: 14
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.on ? "bluetooth" : "bluetooth_disabled"
        tone: root.on ? root.theme.accent : root.theme.inactive
        title: "Bluetooth"
        subtitle: !root.adapter ? "No adapter" : !root.on ? "Off"
                : root.connectedCount + " connected"
        extras: [
            Toggle {
                theme: root.theme
                checked: root.on
                onToggled: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
            }
        ]
    }

    Text {
        visible: root.on && root.devices.length === 0
        text: "No paired devices"
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 12 }
    }

    Column {
        Layout.fillWidth: true
        visible: root.on
        spacing: 4

        Repeater {
            model: root.devices

            Rectangle {
                required property var modelData
                width: parent.width
                height: 44
                radius: 12
                color: devMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 10

                    Text {
                        text: {
                            const i = modelData.icon || "";
                            return i.includes("audio") || i.includes("headset") ? "headphones"
                                 : i.includes("mouse") ? "mouse"
                                 : i.includes("keyboard") ? "keyboard"
                                 : i.includes("phone") ? "smartphone"
                                 : i.includes("game") ? "sports_esports" : "bluetooth";
                        }
                        color: modelData.connected ? root.theme.accent : root.theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 20 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name || modelData.address
                            color: root.theme.fg
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            text: modelData.connected ? "Connected" : "Paired"
                            color: root.theme.fg1
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                    }
                    Text {
                        visible: modelData.connected && modelData.batteryAvailable
                        text: Math.round(modelData.battery * 100) + "%"
                        color: modelData.battery <= 0.2 ? root.theme.error : root.theme.fg1
                        font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
                    }
                }

                MouseArea {
                    id: devMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.connected = !modelData.connected
                }
            }
        }
    }
}
