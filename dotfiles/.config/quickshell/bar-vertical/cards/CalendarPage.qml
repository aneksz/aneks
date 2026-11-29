// cards/CalendarPage.qml
// The control centre's Calendar tab: a tall clock down the left, and on the
// right a date banner over the month grid (neighbouring days dimmed).
// Arrows or scroll change the month; the middle button jumps back to today.
import QtQuick
import QtQuick.Layouts
import Quickshell

RowLayout {
    id: root
    property var theme
    property int pageHeight: 520

    SystemClock { id: clock; precision: SystemClock.Seconds }

    property int monthOffset: 0
    readonly property date now: clock.date
    readonly property date shown: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)
    // Monday-first grid, always six rows so the layout never jumps
    readonly property int lead: (shown.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
    readonly property int daysInPrev: new Date(shown.getFullYear(), shown.getMonth(), 0).getDate()

    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }
    readonly property real yearProgress: {
        const y = now.getFullYear();
        return (now - new Date(y, 0, 1)) / (new Date(y + 1, 0, 1) - new Date(y, 0, 1));
    }

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 10

    // ── Clock pillar ────────────────────────────────────────────
    Rectangle {
        Layout.fillHeight: true
        implicitWidth: 86
        radius: 18
        color: root.theme.surfaceAlt

        Column {
            anchors.centerIn: parent
            spacing: 8

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "hh")
                color: root.theme.fg0
                font { family: root.theme.font; pixelSize: 40; bold: true; features: { "tnum": 1 } }
            }
            // Three dots; the middle one ticks with the seconds
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: 7
                        height: 7
                        radius: 4
                        color: root.theme.accent
                        opacity: index === 1 ? (root.now.getSeconds() % 2 === 0 ? 1 : 0.35) : 0.85
                        Behavior on opacity { NumberAnimation { duration: 300 } }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "mm")
                color: root.theme.fg0
                font { family: root.theme.font; pixelSize: 40; bold: true; features: { "tnum": 1 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(root.now, "ddd").toUpperCase()
                color: root.theme.accent
                font { family: root.theme.font; pixelSize: 15; bold: true; letterSpacing: 1 }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 10

        // ── Date banner ─────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 84
            radius: 18
            color: root.theme.accent

            RowLayout {
                anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
                spacing: 10
                Text {
                    text: root.now.getDate()
                    color: root.theme.bg
                    font { family: root.theme.font; pixelSize: 46; bold: true; features: { "tnum": 1 } }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: -2
                    Text {
                        Layout.fillWidth: true
                        text: Qt.formatDate(root.now, "MMMM").toUpperCase()
                        color: root.theme.bg
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 18; bold: true }
                    }
                    Text {
                        text: Qt.formatDate(root.now, "yyyy")
                        color: root.theme.bg
                        opacity: 0.8
                        font { family: root.theme.font; pixelSize: 14; weight: Font.Medium }
                    }
                }
                // Week number, ringed by how far through the year we are
                Item {
                    implicitWidth: 54
                    implicitHeight: 54
                    Canvas {
                        id: ring
                        anchors.fill: parent
                        property real p: root.yearProgress
                        onPChanged: requestPaint()
                        Connections { target: root.theme; function onBgChanged() { ring.requestPaint(); } }
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const r = width / 2 - 3;
                            ctx.lineWidth = 3;
                            ctx.lineCap = "round";
                            ctx.strokeStyle = Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, 0.25);
                            ctx.beginPath();
                            ctx.arc(width / 2, height / 2, r, 0, Math.PI * 2);
                            ctx.stroke();
                            ctx.strokeStyle = root.theme.bg;
                            ctx.beginPath();
                            ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * p);
                            ctx.stroke();
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: -3
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "WK"
                            color: root.theme.bg
                            opacity: 0.75
                            font { family: root.theme.font; pixelSize: 9; bold: true; letterSpacing: 0.5 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.isoWeek(root.now)
                            color: root.theme.bg
                            font { family: root.theme.font; pixelSize: 16; bold: true; features: { "tnum": 1 } }
                        }
                    }
                }
            }
        }

        // ── Month ───────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 18
            color: root.theme.surfaceAlt
            border { width: 1; color: Qt.lighter(root.theme.surfaceAlt, 1.25) }

            RowLayout {
                id: monthHead
                anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 10; topMargin: 12 }
                spacing: 6
                Text {
                    Layout.fillWidth: true
                    text: Qt.formatDate(root.shown, "MMMM yyyy").toUpperCase()
                    color: root.theme.fg0
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; letterSpacing: 1 }
                }
                RingButton { theme: root.theme; icon: "chevron_left"; onClicked: root.monthOffset-- }
                RingButton { theme: root.theme; icon: "event"; lit: root.monthOffset !== 0; onClicked: root.monthOffset = 0 }
                RingButton { theme: root.theme; icon: "chevron_right"; onClicked: root.monthOffset++ }
            }

            Item {
                id: grid
                anchors { left: parent.left; right: parent.right; top: monthHead.bottom; bottom: parent.bottom; margins: 8; topMargin: 10 }

                readonly property real cellW: width / 7
                readonly property real headH: 22
                readonly property real cellH: (height - headH) / 6

                Repeater {
                    model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
                    Text {
                        required property string modelData
                        required property int index
                        x: index * grid.cellW
                        width: grid.cellW
                        height: grid.headH
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: root.theme.accent
                        opacity: index >= 5 ? 1 : 0.8
                        font { family: root.theme.font; pixelSize: 10; bold: true; letterSpacing: 0.5 }
                    }
                }

                Repeater {
                    model: 42
                    Item {
                        required property int index
                        readonly property int day: index - root.lead + 1
                        readonly property bool inMonth: day >= 1 && day <= root.daysInMonth
                        readonly property int shownDay: day < 1 ? root.daysInPrev + day : day > root.daysInMonth ? day - root.daysInMonth : day
                        readonly property bool isToday: inMonth && root.monthOffset === 0 && day === root.now.getDate()

                        x: (index % 7) * grid.cellW
                        y: grid.headH + Math.floor(index / 7) * grid.cellH
                        width: grid.cellW
                        height: grid.cellH

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(34, Math.min(parent.width, parent.height) - 2)
                            height: width
                            radius: width / 2
                            color: parent.isToday ? root.theme.warning
                                 : dayMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.35) : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.shownDay
                            color: parent.isToday ? root.theme.bg : root.theme.fg0
                            opacity: parent.inMonth ? 1 : 0.3
                            font { family: root.theme.font; pixelSize: 13; weight: parent.isToday ? Font.Bold : Font.Medium; features: { "tnum": 1 } }
                        }
                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            // clicking a dimmed day jumps to its month
                            onClicked: if (!parent.inMonth) root.monthOffset += parent.day < 1 ? -1 : 1
                        }
                    }
                }
            }

            WheelHandler {
                onWheel: e => root.monthOffset += e.angleDelta.y > 0 ? -1 : 1
            }
        }
    }

    // Outlined round button, as in the reference
    component RingButton: Rectangle {
        id: rb
        property var theme
        property string icon
        property bool lit: false
        signal clicked()
        implicitWidth: 30
        implicitHeight: 30
        radius: 15
        color: rbMouse.containsMouse ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.18) : "transparent"
        border { width: 1.5; color: Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, rb.lit ? 1 : 0.5) }
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: rb.icon
            color: rb.theme.accent
            font { family: "Material Symbols Outlined"; pixelSize: 17 }
        }
        MouseArea {
            id: rbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }
}
