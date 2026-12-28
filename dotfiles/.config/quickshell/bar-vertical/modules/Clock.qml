// modules/Clock.qml
// Time stacked for a vertical bar: hours over minutes, date underneath.
// On the top bar: "16:41" with the short day over the date beside it.
import QtQuick
import Quickshell

Item {
    id: root

    property var theme
    property bool active: false
    property bool horizontal: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    implicitWidth: horizontal ? row.implicitWidth + 20 : 38
    implicitHeight: horizontal ? 38 : column.implicitHeight + 14

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.active ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
             : mouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    // Top bar: "16:41", then the short day over the date, a small gap
    // between them, the pair centred on the time's digits
    Row {
        id: row
        visible: root.horizontal
        anchors.centerIn: parent
        spacing: 7

        Row {
            id: timeRow
            Text {
                id: hh
                text: Qt.formatTime(clock.date, "hh")
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 19; weight: Font.Bold; features: { "tnum": 1 } }
            }
            Text {
                text: ":"
                color: root.theme.fg1
                font: hh.font
            }
            Text {
                text: Qt.formatTime(clock.date, "mm")
                color: root.theme.accent
                font: hh.font
            }
        }

        Item {
            id: dateBlock
            width: Math.max(dayText.implicitWidth, dateText.implicitWidth)
            height: timeRow.height

            // Where the ink actually is, from the text itself: the font's
            // reported cap height didn't match how it draws them, which left
            // the day ~3 px above the digits
            TextMetrics { id: timeInk; font: hh.font; text: hh.text }
            TextMetrics { id: dayInk; font: dayText.font; text: dayText.text }
            TextMetrics { id: dateInk; font: dateText.font; text: dateText.text }
            // the time's digits, in this item's coordinates (same height and y as the time)
            readonly property real digitsTop: hh.baselineOffset + timeInk.tightBoundingRect.y
            readonly property real digitsMiddle: digitsTop + timeInk.tightBoundingRect.height / 2
            // the day and date as one block, a small gap between, centred on the digits
            readonly property real lineGap: 3
            readonly property real dayInkH: dayInk.tightBoundingRect.height
            readonly property real dateInkH: dateInk.tightBoundingRect.height
            readonly property real pairTop: digitsMiddle - (dayInkH + lineGap + dateInkH) / 2

            Text {
                id: dayText
                y: dateBlock.pairTop - (baselineOffset + dayInk.tightBoundingRect.y)
                text: Qt.formatDate(clock.date, "ddd")
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 9; weight: Font.Bold; capitalization: Font.AllUppercase; letterSpacing: 0.4 }
            }
            Text {
                id: dateText
                y: dateBlock.pairTop + dateBlock.dayInkH + dateBlock.lineGap - (baselineOffset + dateInk.tightBoundingRect.y)
                text: Qt.formatDate(clock.date, "d MMM")
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 9; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
    }

    // Side bar
    Column {
        id: column
        visible: !root.horizontal
        anchors.centerIn: parent
        spacing: -2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "hh")
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 16; weight: Font.Bold; features: { "tnum": 1 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "mm")
            color: root.theme.accent
            font { family: root.theme.font; pixelSize: 16; weight: Font.Bold; features: { "tnum": 1 } }
        }
        Item { width: 1; height: 5 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dd")
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 10; weight: Font.DemiBold; features: { "tnum": 1 } }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "MMM").toUpperCase()
            color: root.theme.inactive
            font { family: root.theme.font; pixelSize: 8; weight: Font.Bold; letterSpacing: 0.5 }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
