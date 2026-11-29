// cards/CalendarPage.qml
// The control centre's Calendar tab: a full-width month (neighbouring days
// dimmed), arrows or scroll to change month, and a few facts about today.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    property var theme
    property int pageHeight: 520

    SystemClock { id: clock; precision: SystemClock.Minutes }

    property int monthOffset: 0
    readonly property date today: clock.date
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    // Monday-first grid: leading days from the previous month, then this month
    readonly property int lead: (shown.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
    readonly property int daysInPrev: new Date(shown.getFullYear(), shown.getMonth(), 0).getDate()
    readonly property int rows: Math.ceil((lead + daysInMonth) / 7)

    // Facts for the footer
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }
    readonly property int dayOfYear: Math.round((new Date(today.getFullYear(), today.getMonth(), today.getDate()) - new Date(today.getFullYear(), 0, 1)) / 86400000) + 1
    readonly property int daysInYear: new Date(today.getFullYear(), 1, 29).getMonth() === 1 ? 366 : 365
    readonly property int daysLeftInMonth: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate() - today.getDate()

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 14

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "calendar_month"
        title: Qt.formatDate(root.today, "dddd")
        subtitle: Qt.formatDate(root.today, "d MMMM yyyy")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        Text {
            text: Qt.formatDate(root.shown, "MMMM")
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 18; bold: true }
        }
        Text {
            Layout.fillWidth: true
            text: Qt.formatDate(root.shown, "yyyy")
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 18 }
        }
        IconButton { theme: root.theme; icon: "today"; size: 30; visible: root.monthOffset !== 0; onClicked: root.monthOffset = 0 }
        IconButton { theme: root.theme; icon: "chevron_left"; size: 30; onClicked: root.monthOffset-- }
        IconButton { theme: root.theme; icon: "chevron_right"; size: 30; onClicked: root.monthOffset++ }
    }

    // ── Month grid, stretched to the page ───────────────────────
    Item {
        id: gridBox
        Layout.fillWidth: true
        Layout.fillHeight: true

        readonly property real cellW: width / 7
        readonly property real headH: 24
        readonly property real cellH: Math.min(52, (height - headH) / root.rows)

        Repeater {
            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            Text {
                required property string modelData
                required property int index
                x: index * gridBox.cellW
                width: gridBox.cellW
                height: gridBox.headH
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? root.theme.accent : root.theme.inactive
                font { family: root.theme.font; pixelSize: 11; weight: Font.Bold }
            }
        }

        Repeater {
            model: root.rows * 7
            Item {
                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool inMonth: day >= 1 && day <= root.daysInMonth
                readonly property int shownDay: day < 1 ? root.daysInPrev + day : day > root.daysInMonth ? day - root.daysInMonth : day
                readonly property bool isToday: inMonth && root.monthOffset === 0 && day === root.today.getDate()
                readonly property bool weekend: index % 7 >= 5

                x: (index % 7) * gridBox.cellW
                y: gridBox.headH + Math.floor(index / 7) * gridBox.cellH
                width: gridBox.cellW
                height: gridBox.cellH

                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height) - 6
                    height: width
                    radius: width / 2
                    color: parent.isToday ? root.theme.accent
                         : dayMouse.containsMouse && parent.inMonth ? root.theme.surfaceAlt : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.shownDay
                    color: parent.isToday ? root.theme.bg
                         : !parent.inMonth ? root.theme.inactive
                         : parent.weekend ? root.theme.fg1 : root.theme.fg
                    opacity: parent.inMonth ? 1 : 0.45
                    font { family: root.theme.font; pixelSize: 14; weight: parent.isToday ? Font.Bold : Font.Normal; features: { "tnum": 1 } }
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

        WheelHandler {
            onWheel: e => root.monthOffset += e.angleDelta.y > 0 ? -1 : 1
        }
    }

    // ── Today at a glance ───────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Fact { theme: root.theme; value: "Week " + root.isoWeek(root.today); label: "ISO week" }
        Fact { theme: root.theme; value: root.dayOfYear + " / " + root.daysInYear; label: "Day of the year" }
        Fact {
            theme: root.theme
            value: root.daysLeftInMonth === 0 ? "Last day" : root.daysLeftInMonth + (root.daysLeftInMonth === 1 ? " day" : " days")
            label: root.daysLeftInMonth === 0 ? "of the month" : "left this month"
        }
    }

    component Fact: Rectangle {
        id: f
        property var theme
        property string value
        property string label
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 58
        radius: 14
        color: theme.surfaceAlt
        Column {
            anchors.centerIn: parent
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: f.value
                color: f.theme.fg
                font { family: f.theme.font; pixelSize: 14; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: f.label
                color: f.theme.fg1
                font { family: f.theme.font; pixelSize: 10 }
            }
        }
    }
}
