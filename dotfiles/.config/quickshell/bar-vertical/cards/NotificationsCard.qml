// cards/NotificationsCard.qml
// Notification history with Do Not Disturb and Clear all.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var notifications           // services/Notifications.qml
    property int listHeight: 340
    property int pageHeight: 0           // the control centre sets this so the page fills its panel
    readonly property bool empty: root.notifications.history.length === 0

    function ago(n) {
        const t = root.notifications.times[n.id] || Date.now();
        const m = Math.floor((Date.now() - t) / 60000);
        return m < 1 ? "now" : m < 60 ? m + "m" : m < 1440 ? Math.floor(m / 60) + "h" : Math.floor(m / 1440) + "d";
    }

    spacing: 12
    width: 380
    height: pageHeight > 0 ? pageHeight : implicitHeight

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.notifications.dnd ? "notifications_off" : "notifications"
        tone: root.notifications.dnd ? root.theme.inactive : root.theme.accent
        title: "Notifications"
        // nothing under the title when empty: "All caught up!" is in the middle of the page
        subtitle: root.notifications.history.length === 0 ? ""
                : root.notifications.history.length + (root.notifications.history.length === 1 ? " notification" : " notifications")
        extras: [
            Toggle {
                theme: root.theme
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                checked: root.notifications.dnd
                onToggled: root.notifications.dnd = !root.notifications.dnd
            },
            // Pill the same height as the DND switch
            Rectangle {
                visible: root.notifications.history.length > 0
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                width: clearRow.implicitWidth + 16
                height: 22
                radius: 11
                color: clearMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : root.theme.surfaceAlt
                Behavior on color { ColorAnimation { duration: 120 } }
                Row {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "clear_all"
                        color: root.theme.fg1
                        font { family: "Material Symbols Outlined"; pixelSize: 14 }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Clear"
                        color: root.theme.fg1
                        font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold }
                    }
                }
                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.notifications.clearAll()
                }
            }
        ]
    }

    Text {
        visible: root.notifications.dnd
        text: "Do Not Disturb is on: new notifications are kept here without a toast."
        color: root.theme.fg1
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        font { family: root.theme.font; pixelSize: 11 }
    }

    // Nothing here: a big bell in the middle of the page
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: root.pageHeight > 0 ? -1 : 160
        visible: root.empty

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            spacing: 14
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.notifications.dnd ? "notifications_off" : "notifications"
                color: root.theme.inactive
                font { family: "Material Symbols Outlined"; pixelSize: 72; variableAxes: { "FILL": 1 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "All caught up!"
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 16; weight: Font.Medium }
            }
        }
    }

    ListView {
        Layout.fillWidth: true
        visible: !root.empty
        Layout.fillHeight: root.pageHeight > 0
        Layout.preferredHeight: root.pageHeight > 0 ? -1 : Math.min(root.listHeight, contentHeight)
        clip: true
        spacing: 6
        model: root.notifications.history
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: row.implicitHeight + 20
            radius: 12
            color: itemMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.15) : root.theme.surfaceAlt

            readonly property string glyph: root.notifications.glyphFor(modelData)
            readonly property string image: glyph === "" ? root.notifications.imageFor(modelData) : ""

            MouseArea {
                id: itemMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.notifications.activate(modelData)
            }

            RowLayout {
                id: row
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 10

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: glyph !== "" || !pic.visible ? 16 : 8
                    color: pic.visible ? "transparent" : Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.16)
                    clip: true
                    Image {
                        id: pic
                        anchors.fill: parent
                        source: image
                        visible: image !== "" && status === Image.Ready
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(64, 64)
                        asynchronous: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !pic.visible
                        text: glyph !== "" ? glyph : "notifications"
                        color: root.theme.accent
                        font { family: "Material Symbols Outlined"; pixelSize: 17 }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: modelData.summary
                            color: root.theme.fg
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            text: root.ago(modelData)
                            color: root.theme.fg1
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                        Text {
                            text: "close"
                            color: closeMouse.containsMouse ? root.theme.fg : root.theme.fg1
                            font { family: "Material Symbols Outlined"; pixelSize: 15 }
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.dismiss()
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: modelData.body
                        textFormat: Text.StyledText
                        color: root.theme.fg1
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 11 }
                    }
                    Text {
                        text: modelData.appName || ""
                        color: root.theme.fg1
                        opacity: 0.8
                        font { family: root.theme.font; pixelSize: 10 }
                    }
                }
            }
        }
    }
}
