// cards/CalendarCard.qml
// Month calendar, today highlighted; arrows or scroll change the month.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    property var theme

    SystemClock { id: clock; precision: SystemClock.Minutes }

    property int monthOffset: 0
    // Date picked by clicking a day (null = none). The "today" button clears it.
    property var selected: null
    function sameDay(a, b) {
        return !!a && !!b && a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }
    readonly property date today: clock.date
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    // Monday-first grid: leading days from the previous month, then this month
    readonly property int lead: (shown.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()

    spacing: 12
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "calendar_month"
        title: Qt.formatDate(root.today, "dddd")
        subtitle: Qt.formatDate(root.today, "d MMMM yyyy")
    }

    RowLayout {
        Layout.fillWidth: true
        Text {
            text: Qt.formatDate(root.shown, "MMMM yyyy")
            color: root.theme.fg
            Layout.fillWidth: true
            font { family: root.theme.font; pixelSize: 14; weight: Font.DemiBold }
        }
        IconButton { theme: root.theme; icon: "chevron_left"; size: 28; onClicked: root.monthOffset-- }
        IconButton {
            theme: root.theme; icon: "today"; size: 28
            visible: root.monthOffset !== 0 || root.selected !== null
            onClicked: { root.monthOffset = 0; root.selected = null; }
        }
        IconButton { theme: root.theme; icon: "chevron_right"; size: 28; onClicked: root.monthOffset++ }
    }

    Grid {
        columns: 7
        columnSpacing: 4
        rowSpacing: 4
        Layout.alignment: Qt.AlignHCenter

        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            Text {
                width: 36
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? root.theme.accent : root.theme.inactive
                font { family: root.theme.font; pixelSize: 11; weight: Font.Bold }
            }
        }

        Repeater {
            model: 42
            Rectangle {
                id: cell
                readonly property int day: index - root.lead + 1
                readonly property bool inMonth: day >= 1 && day <= root.daysInMonth
                readonly property bool isToday: inMonth && root.monthOffset === 0 && day === root.today.getDate()
                readonly property date date: new Date(root.shown.getFullYear(), root.shown.getMonth(), day)
                readonly property bool isSelected: inMonth && root.sameDay(root.selected, date)

                width: 36
                height: 30
                radius: 15
                visible: index < 35 || root.lead + root.daysInMonth > 35   // drop an empty sixth row
                // Today: filled. Selected: outlined (and tinted). Hover: faint.
                color: isToday ? root.theme.accent
                     : isSelected ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
                     : inMonth && dayMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.08)
                     : "transparent"
                border.width: isSelected ? 1.5 : 0
                border.color: isToday ? root.theme.bg : root.theme.accent
                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: parent.inMonth ? parent.day : ""
                    color: parent.isToday ? root.theme.bg : parent.isSelected ? root.theme.accent : index % 7 >= 5 ? root.theme.fg1 : root.theme.fg
                    font { family: root.theme.font; pixelSize: 12; weight: parent.isToday || parent.isSelected ? Font.Bold : Font.Normal; features: { "tnum": 1 } }
                }

                // Click to select a day, click it again to clear
                MouseArea {
                    id: dayMouse
                    anchors.fill: parent
                    enabled: cell.inMonth
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected = cell.isSelected ? null : cell.date
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => root.monthOffset += e.angleDelta.y > 0 ? -1 : 1
    }
}
