// windows/ToastCard.qml
// One toast: picture or glyph, app and time, summary, body, action buttons
// and a line that shrinks until it closes. Hover pauses it; click runs the
// notification's default action. Critical notifications stay until closed.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications

Rectangle {
    id: root

    property var theme
    property var service                 // services/Notifications.qml
    property var notif                   // Quickshell Notification
    property int timeout: 6000
    property bool framed: true           // false inside the bar's toast shape (it draws the background)

    readonly property bool critical: notif && notif.urgency === NotificationUrgency.Critical
    readonly property string glyph: notif ? service.glyphFor(notif) : ""
    readonly property string image: notif && glyph === "" ? service.imageFor(notif) : ""
    readonly property color tone: critical ? theme.error : theme.accent
    property real progress: 0            // 0 → 1 over the timeout

    width: 360
    height: content.implicitHeight + 32
    radius: 16
    color: framed ? theme.bg : "transparent"
    border.width: framed ? 1 : 0
    border.color: critical ? Qt.rgba(theme.error.r, theme.error.g, theme.error.b, 0.5)
                           : Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.07)

    // Slide in from the bar
    opacity: 0
    transform: Translate { id: slide; x: -24 }
    Component.onCompleted: { appear.start(); if (!critical) life.start(); }
    ParallelAnimation {
        id: appear
        NumberAnimation { target: root; property: "opacity"; to: 1; duration: 200 }
        NumberAnimation { target: slide; property: "x"; to: 0; duration: 320; easing.type: Easing.OutCubic }
    }

    NumberAnimation {
        id: life
        target: root
        property: "progress"
        from: 0; to: 1
        duration: root.timeout
        onFinished: root.service.removePopup(root.notif)
    }

    HoverHandler {
        onHoveredChanged: {
            if (root.critical)
                return;
            hovered ? life.pause() : life.resume();
        }
    }
    TapHandler {
        onTapped: root.service.activate(root.notif)
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // Picture: album art / app icon, or a glyph for built-in ones
            Rectangle {
                Layout.alignment: Qt.AlignTop
                implicitWidth: 44
                implicitHeight: 44
                radius: root.glyph !== "" || root.image === "" ? 22 : 10
                color: root.glyph !== "" || img.status !== Image.Ready ? Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.16) : "transparent"
                clip: true

                Image {
                    id: img
                    anchors.fill: parent
                    visible: root.image !== "" && status === Image.Ready
                    source: root.image
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(88, 88)
                }
                Text {
                    anchors.centerIn: parent
                    visible: !img.visible
                    text: root.glyph !== "" ? root.glyph : root.critical ? "priority_high" : "notifications"
                    color: root.tone
                    font { family: "Material Symbols Outlined"; pixelSize: 22 }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: root.notif ? (root.notif.appName || "Notification") : ""
                        color: root.tone
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold }
                    }
                    Text {
                        text: "now"
                        color: root.theme.inactive
                        font { family: root.theme.font; pixelSize: 11 }
                    }
                    Text {
                        text: "close"
                        color: closeMouse.containsMouse ? root.theme.fg : root.theme.inactive
                        font { family: "Material Symbols Outlined"; pixelSize: 16 }
                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.notif.dismiss()
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: root.notif ? root.notif.summary : ""
                    color: root.theme.fg
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notif ? root.notif.body : ""
                    textFormat: Text.StyledText
                    color: root.theme.fg1
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 12 }
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }
            }
        }

        // Action buttons (the default action runs on a plain click instead)
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: actions.count > 0
            Repeater {
                id: actions
                model: root.notif ? Array.from(root.notif.actions).filter(a => a.identifier !== "default") : []
                Rectangle {
                    required property var modelData
                    width: label.implicitWidth + 24
                    height: 30
                    radius: 15
                    color: actMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : root.theme.surfaceAlt
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: modelData.text
                        color: root.theme.fg
                        font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { modelData.invoke(); root.notif.dismiss(); }
                    }
                }
            }
        }
    }

    // Critical, without a frame: a red strip down the left instead of a red edge
    Rectangle {
        visible: root.critical && !root.framed
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: 12; bottomMargin: 12 }
        width: 3
        radius: 2
        color: root.theme.error
    }

    // Time left
    Rectangle {
        visible: !root.critical
        anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
        width: (parent.width - 40) * (1 - root.progress)
        height: 2
        radius: 1
        color: root.tone
        opacity: 0.6
    }
}
