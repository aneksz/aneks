// cards/CalendarPage.qml
// The control centre's Calendar tab: a date banner across the top, then a
// tall clock beside the month grid (neighbouring days dimmed), and the
// chosen day's events underneath.
// Arrows or scroll change the month; the middle button jumps back to today.
// Click a day to choose it; + adds an event to it (title, optional times,
// repeat). Days with events get a dot. Events are .ics files kept on this PC
// (~/.local/share/calendars/personal) by scripts/events.py, which also
// lists Victorian public holidays (their day numbers are tinted).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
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

    // ── Events ──────────────────────────────────────────────
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py"
    property date selected: new Date(now.getFullYear(), now.getMonth(), now.getDate())
    property var events: []              // occurrences across the 42 days on the grid
    property bool adding: false
    function iso(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }
    function gridDate(i) { return new Date(shown.getFullYear(), shown.getMonth(), i - lead + 1); }
    readonly property var dayCounts: {
        const c = {};
        for (const e of events) if (!e.holiday) c[e.date] = (c[e.date] || 0) + 1;
        return c;
    }
    readonly property var holidayDays: {
        const h = {};
        for (const e of events) if (e.holiday) h[e.date] = true;
        return h;
    }
    readonly property var dayEvents: events.filter(e => e.date === iso(selected))
    // the chosen day may be outside the grid (today, after paging months)
    onSelectedChanged: loadEvents()
    onShownChanged: loadEvents()
    Component.onCompleted: loadEvents()
    // a list still running is left to finish, then run again (restarting
    // a Process straight away can leave nothing running)
    property bool pending: false
    function loadEvents() {
        pending = true;
        if (!listProc.running) startList();
    }
    function startList() {
        pending = false;
        const a = gridDate(0), b = gridDate(41);
        const from = selected < a ? selected : a, to = selected > b ? selected : b;
        listProc.command = ["python3", script, "list", iso(from), iso(to)];
        listProc.running = true;
    }
    Process {
        id: listProc
        onRunningChanged: if (!running && root.pending) root.startList()
        stdout: StdioCollector {
            onStreamFinished: { if (!root.pending) try { root.events = JSON.parse(text); } catch (e) {} }
        }
    }
    Process {
        id: writeProc
        onExited: root.loadEvents()
    }
    // "9", "930", "9:30", "14" → "09:30"-style, "" if empty, null if nonsense
    function normTime(t) {
        t = t.trim();
        if (t === "") return "";
        const m = t.match(/^(\d{1,2})(?::?(\d{2}))?$/);
        if (!m) return null;
        const h = +m[1], mi = m[2] ? +m[2] : 0;
        if (h > 23 || mi > 59) return null;
        return String(h).padStart(2, "0") + ":" + String(mi).padStart(2, "0");
    }
    function startAdding() {
        titleF.input.text = ""; startF.input.text = ""; endF.input.text = ""; form.repeat = "none";
        adding = true;
        Qt.callLater(() => titleF.input.forceActiveFocus());
    }
    function save() {
        const st = normTime(startF.input.text), en = normTime(endF.input.text);
        if (titleF.input.text.trim() === "" || st === null || en === null || (en !== "" && st === "")) return;
        const cmd = ["python3", script, "add", iso(selected), titleF.input.text.trim()];
        if (st !== "") cmd.push("--start", st);
        if (en !== "") cmd.push("--end", en);
        cmd.push("--repeat", form.repeat);
        writeProc.command = cmd;
        writeProc.running = true;
        adding = false;
    }
    function remove(uid) {
        writeProc.command = ["python3", script, "delete", uid];
        writeProc.running = true;
    }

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

    // ── Date banner ─────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 72
        radius: 18
        color: root.theme.accent

        RowLayout {
            anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
            spacing: 10
            Text {
                text: root.now.getDate()
                color: root.theme.bg
                font { family: root.theme.font; pixelSize: 40; bold: true; features: { "tnum": 1 } }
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

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 262
        Layout.fillHeight: false         // nested layouts fill by default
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
                        readonly property date when: root.gridDate(index)
                        readonly property bool isSelected: root.iso(when) === root.iso(root.selected)
                        readonly property int count: root.dayCounts[root.iso(when)] || 0
                        readonly property bool holiday: !!root.holidayDays[root.iso(when)]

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
                            border { width: parent.isSelected && !parent.isToday ? 1.5 : 0; color: root.theme.accent }
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        // has events
                        Rectangle {
                            visible: parent.count > 0
                            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 9 }
                            width: 4
                            height: 4
                            radius: 2
                            color: parent.isToday ? root.theme.bg : root.theme.accent
                            opacity: parent.inMonth ? 1 : 0.4
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.shownDay
                            anchors.verticalCenterOffset: parent.count > 0 ? -2 : 0
                            color: parent.isToday ? root.theme.bg : parent.holiday ? root.theme.warning : root.theme.fg0
                            opacity: parent.inMonth ? 1 : 0.3
                            font { family: root.theme.font; pixelSize: 13; weight: parent.isToday ? Font.Bold : Font.Medium; features: { "tnum": 1 } }
                        }
                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            // choose the day; a dimmed one also jumps to its month
                            onClicked: {
                                root.adding = false;
                                root.selected = parent.when;
                                if (!parent.inMonth) root.monthOffset += parent.day < 1 ? -1 : 1;
                            }
                        }
                    }
                }
            }

            WheelHandler {
                onWheel: e => root.monthOffset += e.angleDelta.y > 0 ? -1 : 1
            }
        }
    }

    // ── The chosen day's events / new event ─────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 18
        color: root.theme.surfaceAlt
        border { width: 1; color: Qt.lighter(root.theme.surfaceAlt, 1.25) }

        RowLayout {
            id: evHead
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 14; rightMargin: 10; topMargin: 10 }
            spacing: 6
            Text {
                Layout.fillWidth: true
                text: (root.adding ? "NEW EVENT · " : "")
                    + (root.iso(root.selected) === root.iso(root.now) ? "TODAY" : Qt.formatDate(root.selected, "ddd d MMM").toUpperCase())
                color: root.theme.fg0
                elide: Text.ElideRight
                font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; letterSpacing: 1 }
            }
            RingButton { visible: root.adding; theme: root.theme; icon: "close"; onClicked: root.adding = false }
            RingButton { theme: root.theme; icon: root.adding ? "check" : "add"; lit: root.adding; onClicked: root.adding ? root.save() : root.startAdding() }
        }

        // list
        ListView {
            id: evList
            visible: !root.adding
            anchors { left: parent.left; right: parent.right; top: evHead.bottom; bottom: parent.bottom; margins: 10; topMargin: 8 }
            clip: true
            spacing: 4
            model: root.dayEvents
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: row
                required property var modelData
                width: evList.width
                height: 34
                radius: 10
                color: rowMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.25) : "transparent"
                MouseArea { id: rowMouse; anchors.fill: parent; hoverEnabled: true }
                Rectangle {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: 20
                    radius: 2
                    color: row.modelData.holiday ? root.theme.warning : root.theme.accent
                }
                Text {
                    id: when
                    x: 16
                    width: 86
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.holiday ? "Holiday" : row.modelData.allDay ? "All day" : row.modelData.start + (row.modelData.end ? "–" + row.modelData.end : "")
                    color: row.modelData.holiday ? root.theme.warning : root.theme.accent
                    font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
                Text {
                    anchors { left: when.right; leftMargin: 4; right: rep.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: row.modelData.title
                    color: root.theme.fg0
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 13 }
                }
                Text {
                    id: rep
                    anchors { right: del.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    visible: row.modelData.repeat !== "none"
                    width: visible ? implicitWidth : 0
                    text: "repeat"
                    color: root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 15 }
                }
                Text {
                    id: del
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    visible: !row.modelData.holiday
                    opacity: rowMouse.containsMouse || delMouse.containsMouse ? 1 : 0
                    text: "delete"
                    color: delMouse.containsMouse ? root.theme.error : root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 16 }
                    MouseArea {
                        id: delMouse
                        anchors { fill: parent; margins: -6 }
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.remove(row.modelData.uid)
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: evList.count === 0
                text: "Nothing on · + to add"
                color: root.theme.fg1
                opacity: 0.8
                font { family: root.theme.font; pixelSize: 12 }
            }
        }

        // form
        ColumnLayout {
            id: form
            visible: root.adding
            property string repeat: "none"
            anchors { left: parent.left; right: parent.right; top: evHead.bottom; margins: 10; topMargin: 8 }
            spacing: 8

            component Field: Rectangle {
                id: fld
                property alias input: ti
                property string hint
                property bool bad: false
                property Item next
                implicitHeight: 32
                radius: 16
                color: Qt.lighter(root.theme.surfaceAlt, 1.2)
                border { width: ti.activeFocus || bad ? 1 : 0; color: bad ? root.theme.error : Qt.alpha(root.theme.accent, 0.7) }
                TextInput {
                    id: ti
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.theme.fg0
                    selectionColor: root.theme.accent
                    selectedTextColor: root.theme.bg
                    clip: true
                    font { family: root.theme.font; pixelSize: 13 }
                    KeyNavigation.tab: fld.next
                    Keys.onReturnPressed: root.save()
                    Keys.onEnterPressed: root.save()
                    Keys.onEscapePressed: e => { root.adding = false; e.accepted = true; }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: ti.text === ""
                        text: fld.hint
                        color: root.theme.fg1
                        opacity: 0.7
                        font: ti.font
                    }
                }
            }

            Field { id: titleF; Layout.fillWidth: true; hint: "Title"; next: startF.input }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Field {
                    id: startF
                    Layout.fillWidth: true
                    hint: "Start (e.g. 9:30)"
                    bad: root.normTime(input.text) === null
                    next: endF.input
                }
                Field {
                    id: endF
                    Layout.fillWidth: true
                    hint: "End"
                    bad: root.normTime(input.text) === null || (input.text.trim() !== "" && startF.input.text.trim() === "")
                    next: titleF.input
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: startF.input.text.trim() === "" ? "All day" : ""
                    Layout.preferredWidth: 52
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 12 }
                }
                Item { Layout.fillWidth: true }
                Repeater {
                    model: [["none", "Once"], ["weekly", "Weekly"], ["monthly", "Monthly"], ["yearly", "Yearly"]]
                    Rectangle {
                        required property var modelData
                        readonly property bool on: form.repeat === modelData[0]
                        implicitHeight: 26
                        implicitWidth: lbl.implicitWidth + 20
                        radius: 13
                        color: on ? root.theme.accent : chipMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.35) : Qt.lighter(root.theme.surfaceAlt, 1.2)
                        Text {
                            id: lbl
                            anchors.centerIn: parent
                            text: parent.modelData[1]
                            color: parent.on ? root.theme.bg : root.theme.fg0
                            font { family: root.theme.font; pixelSize: 12; weight: Font.Medium }
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: form.repeat = parent.modelData[0]
                        }
                    }
                }
            }
        }
    }
}
