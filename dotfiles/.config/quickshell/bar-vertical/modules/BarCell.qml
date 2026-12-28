// modules/BarCell.qml
// The building block of the vertical bar: an icon with a small value under it.
// Every status and stat on the bar is one of these, so they all line up.
import QtQuick

Item {
    id: root

    property var theme
    property string icon                 // Material Symbols name (or a glyph, with iconFont)
    property string iconFont: "Material Symbols Outlined"
    property int iconSize: 18
    property string value: ""            // small text under the icon ("" = icon only)
    property color tone: theme.fg1       // icon colour
    property bool active: false          // tinted background, e.g. while its popup is open
    property bool dim: false             // muted look, e.g. Bluetooth off
    property bool inline: false          // value beside the icon (top bar) instead of under it
    property bool badge: false           // small dot on the icon, e.g. "reboot needed"
    property color badgeColor: theme.warning
    property real ring: -1               // 0–1: a level ring around the icon (e.g. low battery); < 0 hides it
    property color ringColor: theme.error
    readonly property bool hovered: mouse.containsMouse

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int delta)           // +1 up, -1 down

    implicitWidth: inline ? Math.max(34, content.implicitWidth + 16) : Math.max(38, valueText.implicitWidth + 10)
    implicitHeight: inline || value === "" ? 34 : 44

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 10
        color: root.active ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18) : mouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Line {
        id: content
        horizontal: root.inline
        anchors.centerIn: parent
        spacing: root.inline ? 5 : 1

        Text {
            id: iconText
            text: root.icon
            color: root.active ? root.theme.accent : root.dim ? root.theme.inactive : root.tone
            font {
                family: root.iconFont
                pixelSize: root.iconSize
            }
            scale: mouse.pressed ? 0.9 : 1.0
            Behavior on scale {
                NumberAnimation {
                    duration: 90
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }

            // the ring: a faint track with the level drawn over it, from the top
            Canvas {
                id: ringCanvas
                visible: root.ring >= 0
                width: 28
                height: 28
                anchors.centerIn: parent
                property real level: Math.max(0, Math.min(1, root.ring))
                property color tone: root.ringColor
                onLevelChanged: requestPaint()
                onToneChanged: requestPaint()
                onVisibleChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d");
                    g.reset();
                    g.lineWidth = 2;
                    g.lineCap = "round";
                    g.strokeStyle = Qt.rgba(tone.r, tone.g, tone.b, 0.22);
                    g.beginPath();
                    g.arc(14, 14, 12, 0, Math.PI * 2);
                    g.stroke();
                    g.strokeStyle = tone;
                    g.beginPath();
                    g.arc(14, 14, 12, -Math.PI / 2, -Math.PI / 2 + Math.max(0.05, level) * Math.PI * 2);
                    g.stroke();
                }
            }

            // the badge: top-right of the icon, ringed in the bar's colour so
            // it reads against the icon
            Rectangle {
                visible: root.badge
                width: 8
                height: 8
                radius: 4
                x: parent.width - width / 2 - 1
                y: -1
                color: root.badgeColor
                border.width: 1.5
                border.color: root.theme.bg
            }
        }

        Text {
            id: valueText
            visible: root.value !== ""
            text: root.value
            color: root.dim ? root.theme.inactive : root.theme.fg
            font {
                family: root.theme.font
                pixelSize: root.inline ? 15 : 13
                weight: Font.DemiBold
                features: {
                    "tnum": 1
                }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : e.button === Qt.MiddleButton ? root.middleClicked() : root.clicked()
        onWheel: e => root.scrolled(e.angleDelta.y > 0 ? 1 : -1)
    }
}
