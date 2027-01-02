// cards/EventForm.qml
// New event for one day: title, optional start/end ("9", "930", "9:30";
// no start = all day), repeat. Enter saves, Escape cancels, Tab moves on.
// Used by the Calendar page and the clock's calendar card; saves through
// scripts/events.py, then emits saved().
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    property var theme
    property string repeat: "none"
    property date day: new Date()
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/events.py"
    signal saved()
    signal cancelled()
    spacing: 8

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
    function iso(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }
    function begin(d) {
        day = d;
        titleF.input.text = ""; startF.input.text = ""; endF.input.text = ""; repeat = "none";
        Qt.callLater(() => titleF.input.forceActiveFocus());
    }
    function save() {
        const st = normTime(startF.input.text), en = normTime(endF.input.text);
        if (titleF.input.text.trim() === "" || st === null || en === null || (en !== "" && st === "")) return;
        const cmd = ["python3", script, "add", iso(day), titleF.input.text.trim()];
        if (st !== "") cmd.push("--start", st);
        if (en !== "") cmd.push("--end", en);
        cmd.push("--repeat", repeat);
        addProc.command = cmd;
        addProc.running = true;
    }
    Process {
        id: addProc
        onExited: root.saved()
    }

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
            Keys.onEscapePressed: e => { root.cancelled(); e.accepted = true; }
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
                readonly property bool on: root.repeat === modelData[0]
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
                    onClicked: root.repeat = parent.modelData[0]
                }
            }
        }
    }
}
