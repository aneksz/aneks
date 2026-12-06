// cards/WeatherCard.qml
// Hover card for the bar's weather cell: conditions now, then the next
// three days with a bar showing each day's low-to-high range.
// Click the cell for the full Weather tab in the control centre.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var weather                 // services/Weather.qml

    readonly property var today: weather && weather.days.length ? weather.days[0] : null
    readonly property var next: weather ? weather.days.slice(1, 4) : []
    // Scale for the range bars: coldest low to warmest high of the three days
    readonly property int lo: next.length ? Math.min(...next.map(d => d.min)) : 0
    readonly property int hi: next.length ? Math.max(...next.map(d => d.max)) : 1

    spacing: 12
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "partly_cloudy_day"
        title: "Weather"
        subtitle: root.weather && root.weather.ready ? "Sunrise " + root.weather.sunrise + "  ·  sunset " + root.weather.sunset : "Loading…"
    }

    // ── Now ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 84
        radius: 14
        color: root.theme.surfaceAlt

        RowLayout {
            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
            spacing: 12
            Text {
                text: root.weather ? root.weather.temp + "°" : "--"
                color: root.theme.accent
                font { family: root.theme.font; pixelSize: 38; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: root.weather ? root.weather.description : ""
                    elide: Text.ElideRight
                    color: root.theme.fg
                    font { family: root.theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
                Text {
                    Layout.fillWidth: true
                    text: root.weather ? "Feels " + root.weather.feels + "°" + (root.today ? "  ·  " + root.today.max + "° / " + root.today.min + "°" : "") : ""
                    elide: Text.ElideRight
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 11 }
                }
            }
            Text {
                text: root.weather ? root.weather.icon : "cloud"
                color: root.theme.accent
                font { family: "Material Symbols Outlined"; pixelSize: 42 }
            }
        }
    }

    // ── Humidity, wind, rain ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Stat { icon: "humidity_percentage"; text: root.weather ? root.weather.humidity + "%" : "--" }
        Stat { icon: "air"; text: root.weather ? root.weather.wind + " km/h" : "--" }
        Stat { icon: "umbrella"; text: root.today ? root.today.rain + "%" : "--" }
    }

    // ── Next three days ──
    Text {
        text: "NEXT 3 DAYS"
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 1 }
        Layout.bottomMargin: -4
    }
    Repeater {
        model: root.next
        RowLayout {
            id: day
            required property var modelData
            required property int index
            Layout.fillWidth: true
            spacing: 10

            Text {
                Layout.preferredWidth: 72
                text: day.index === 0 ? "Tomorrow" : Qt.formatDate(day.modelData.date, "dddd")
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
            }
            Text {
                Layout.preferredWidth: 22
                horizontalAlignment: Text.AlignHCenter
                text: root.weather ? root.weather.iconFor(day.modelData.code, true) : "cloud"
                color: root.theme.accent
                font { family: "Material Symbols Outlined"; pixelSize: 20 }
            }
            Text {
                Layout.preferredWidth: 32
                text: day.modelData.rain > 0 ? day.modelData.rain + "%" : ""
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
            }
            Text {
                Layout.preferredWidth: 26
                horizontalAlignment: Text.AlignRight
                text: day.modelData.min + "°"
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
            }
            // Low-to-high range on a shared scale
            Item {
                Layout.fillWidth: true
                implicitHeight: 6
                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12)
                }
                Rectangle {
                    readonly property real span: Math.max(1, root.hi - root.lo)
                    x: (day.modelData.min - root.lo) / span * parent.width
                    width: Math.max(6, (day.modelData.max - day.modelData.min) / span * parent.width)
                    height: parent.height
                    radius: 3
                    color: root.theme.accent
                }
            }
            Text {
                Layout.preferredWidth: 26
                text: day.modelData.max + "°"
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
    }

    component Stat: Rectangle {
        id: st
        property string icon
        property string text
        Layout.fillWidth: true
        implicitHeight: 34
        radius: 10
        color: root.theme.surfaceAlt
        Row {
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: st.icon
                color: root.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 16 }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: st.text
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
            }
        }
    }
}
