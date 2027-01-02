// cards/CalendarCard.qml
// Month calendar, today highlighted; arrows or scroll change the month.
// Days with events get a dot, public holidays a tinted number, and the
// picked day's (else today's) events are listed underneath. Once the card is
// pinned (click the clock), + adds an event to that day and hovering an
// event shows a delete icon; the control centre's Calendar page does the same. Both use scripts/events.py.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    property var theme
    property bool pinned: false          // clicked open: has the keyboard, so it can take typing
    property bool adding: false
    onPinnedChanged: if (!pinned) adding = false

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

    // ── Events ──────────────────────────────────────────────
    function iso(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }
    readonly property date listDay: selected || today
    property var events: []
    readonly property var dayInfo: {
        const c = {};
        for (const e of events) {
            const k = c[e.date] || (c[e.date] = { count: 0, holiday: false });
            if (e.holiday) k.holiday = true; else k.count++;
        }
        return c;
    }
    readonly property var listEvents: events.filter(e => e.date === iso(listDay))
    property bool pending: false
    function loadEvents() {
        pending = true;
        if (!listProc.running) startList();
    }
    function startList() {
        pending = false;
        const a = new Date(shown.getFullYear(), shown.getMonth(), 1);
        const b = new Date(shown.getFullYear(), shown.getMonth() + 1, 0);
        const from = today < a ? today : a, to = today > b ? today : b;
        listProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py", "list", iso(from), iso(to)];
        listProc.running = true;
    }
    onShownChanged: loadEvents()
    Component.onCompleted: loadEvents()
    Process {
        id: delProc
        onExited: root.loadEvents()
    }
    Process {
        id: listProc
        onRunningChanged: if (!running && root.pending) root.startList()
        stdout: StdioCollector {
            onStreamFinished: { if (!root.pending) try { root.events = JSON.parse(text); } catch (e) {} }
        }
    }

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
                readonly property var info: inMonth ? root.dayInfo[root.iso(date)] : undefined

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
                    anchors.verticalCenterOffset: cell.info && cell.info.count > 0 ? -2 : 0
                    text: parent.inMonth ? parent.day : ""
                    color: parent.isToday ? root.theme.bg : parent.isSelected ? root.theme.accent
                         : cell.info && cell.info.holiday ? root.theme.warning
                         : index % 7 >= 5 ? root.theme.fg1 : root.theme.fg
                    font { family: root.theme.font; pixelSize: 12; weight: parent.isToday || parent.isSelected ? Font.Bold : Font.Normal; features: { "tnum": 1 } }
                }

                Rectangle {
                    visible: !!cell.info && cell.info.count > 0
                    anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 9 }
                    width: 4
                    height: 4
                    radius: 2
                    color: cell.isToday ? root.theme.bg : root.theme.accent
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

    // The picked day's (else today's) events, or the new-event form
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4
        visible: root.listEvents.length > 0 || root.pinned
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: root.theme.inactive; opacity: 0.4 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                Layout.fillWidth: true
                text: (root.adding ? "New event · " : "") + (root.selected ? Qt.formatDate(root.listDay, "dddd d MMMM") : "Today")
                color: root.theme.fg1
                elide: Text.ElideRight
                font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold }
            }
            IconButton { visible: root.adding; theme: root.theme; icon: "close"; size: 24; onClicked: root.adding = false }
            IconButton {
                visible: root.pinned
                theme: root.theme; size: 24
                icon: root.adding ? "check" : "add"
                onClicked: {
                    if (root.adding) form.save();
                    else { root.adding = true; form.begin(root.listDay); }
                }
            }
        }
        EventForm {
            id: form
            visible: root.adding
            Layout.fillWidth: true
            theme: root.theme
            onCancelled: root.adding = false
            onSaved: { root.adding = false; root.loadEvents(); }
        }
        Text {
            visible: !root.adding && root.listEvents.length === 0
            text: "Nothing on"
            color: root.theme.fg1
            opacity: 0.8
            font { family: root.theme.font; pixelSize: 12 }
        }
        Repeater {
            model: root.adding ? [] : root.listEvents.slice(0, 4)
            RowLayout {
                id: evRow
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                HoverHandler { id: rowHover }
                Rectangle {
                    implicitWidth: 3
                    implicitHeight: 16
                    radius: 2
                    color: parent.modelData.holiday ? root.theme.warning : root.theme.accent
                }
                Text {
                    Layout.preferredWidth: 74
                    text: parent.modelData.holiday ? "Holiday" : parent.modelData.allDay ? "All day"
                        : parent.modelData.start + (parent.modelData.end ? "–" + parent.modelData.end : "")
                    color: parent.modelData.holiday ? root.theme.warning : root.theme.accent
                    font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: parent.modelData.title
                    color: root.theme.fg
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 12 }
                }
                // delete, once the card is clicked open (not for holidays)
                Text {
                    visible: root.pinned && !evRow.modelData.holiday
                    opacity: rowHover.hovered ? 1 : 0
                    text: "delete"
                    color: delMouse.containsMouse ? root.theme.error : root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 15 }
                    MouseArea {
                        id: delMouse
                        anchors { fill: parent; margins: -4 }
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            delProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py", "delete", evRow.modelData.uid];
                            delProc.running = true;
                        }
                    }
                }
            }
        }
        Text {
            visible: !root.adding && root.listEvents.length > 4
            text: "+" + (root.listEvents.length - 4) + " more"
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 11 }
        }
    }
}
