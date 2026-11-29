// cards/WeatherPage.qml
// The control centre's Weather tab: current conditions, the next 24 hours,
// and the week with a temperature range bar for each day.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var weather                 // services/Weather.qml
    property int pageHeight: 520

    readonly property var days: weather ? weather.days : []
    readonly property var today: days.length ? days[0] : null
    // Coldest and warmest of the week, for the range bars
    readonly property int weekMin: days.length ? Math.min(...days.map(d => d.min)) : 0
    readonly property int weekMax: days.length ? Math.max(...days.map(d => d.max)) : 1

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 14

    // ── Now ─────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 16
        Text {
            text: root.weather.icon
            color: root.theme.accent
            font { family: "Material Symbols Outlined"; pixelSize: 64 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: root.weather.ready ? root.weather.temp + "°" : "--"
                color: root.theme.fg0
                font { family: root.theme.font; pixelSize: 44; weight: Font.Light; features: { "tnum": 1 } }
            }
            Text {
                text: root.weather.ready ? root.weather.description + " · feels " + root.weather.feels + "°" : "Loading…"
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 12 }
            }
        }
        ColumnLayout {
            visible: root.today !== null
            spacing: 2
            Layout.alignment: Qt.AlignVCenter
            Text {
                Layout.alignment: Qt.AlignRight
                text: root.today ? "H " + root.today.max + "°" : ""
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                Layout.alignment: Qt.AlignRight
                text: root.today ? "L " + root.today.min + "°" : ""
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 13; features: { "tnum": 1 } }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Stat { theme: root.theme; icon: "water_drop"; label: "Humidity"; value: root.weather.humidity + "%" }
        Stat { theme: root.theme; icon: "air"; label: "Wind"; value: root.weather.wind + " km/h" }
        Stat { theme: root.theme; icon: "wb_twilight"; label: "Sunrise"; value: root.weather.sunrise }
        Stat { theme: root.theme; icon: "bedtime"; label: "Sunset"; value: root.weather.sunset }
    }

    // ── Next 24 hours ───────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 104
        radius: 14
        color: root.theme.surfaceAlt
        visible: root.weather.hours && root.weather.hours.length > 0

        RowLayout {
            anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
            spacing: 0
            Repeater {
                model: root.weather.hours
                ColumnLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 4
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.time
                        color: index === 0 ? root.theme.accent : root.theme.fg1
                        font { family: root.theme.font; pixelSize: 11; weight: index === 0 ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.weather.iconFor(modelData.code, modelData.day)
                        color: root.theme.fg
                        font { family: "Material Symbols Outlined"; pixelSize: 22 }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.temp + "°"
                        color: root.theme.fg
                        font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.rain + "%"
                        opacity: modelData.rain > 0 ? 1 : 0
                        color: root.theme.accent
                        font { family: root.theme.font; pixelSize: 10; features: { "tnum": 1 } }
                    }
                }
            }
        }
    }

    // ── The week ────────────────────────────────────────────────
    Text {
        Layout.bottomMargin: -6
        text: "This week"
        color: root.theme.inactive
        font { family: root.theme.font; pixelSize: 11; weight: Font.Bold; letterSpacing: 0.5 }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 0
        Repeater {
            model: root.days
            RowLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10
                Text {
                    Layout.preferredWidth: 48
                    text: index === 0 ? "Today" : Qt.formatDate(modelData.date, "ddd")
                    color: index === 0 ? root.theme.accent : root.theme.fg
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                }
                Text {
                    Layout.preferredWidth: 22
                    text: root.weather.iconFor(modelData.code, true)
                    color: root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 19 }
                }
                Text {
                    Layout.preferredWidth: 36
                    text: modelData.rain > 0 ? modelData.rain + "%" : ""
                    color: root.theme.accent
                    font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                }
                Text {
                    Layout.preferredWidth: 30
                    horizontalAlignment: Text.AlignRight
                    text: modelData.min + "°"
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 13; features: { "tnum": 1 } }
                }
                // Where this day's low-high sits within the whole week
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    readonly property real span: Math.max(1, root.weekMax - root.weekMin)
                    Rectangle {
                        anchors.fill: parent
                        radius: 3
                        color: root.theme.surfaceAlt
                    }
                    Rectangle {
                        x: parent.width * (modelData.min - root.weekMin) / parent.span
                        width: Math.max(6, parent.width * (modelData.max - modelData.min) / parent.span)
                        height: parent.height
                        radius: 3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.55) }
                            GradientStop { position: 1; color: modelData.max >= 30 ? root.theme.warning : root.theme.accent }
                        }
                    }
                }
                Text {
                    Layout.preferredWidth: 30
                    text: modelData.max + "°"
                    color: root.theme.fg
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
            }
        }
    }

    component Stat: Rectangle {
        id: st
        property var theme
        property string icon
        property string label
        property string value
        Layout.fillWidth: true
        implicitHeight: 72
        radius: 14
        color: theme.surfaceAlt
        Column {
            anchors.centerIn: parent
            spacing: 3
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: st.icon
                color: st.theme.accent
                font { family: "Material Symbols Outlined"; pixelSize: 18 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: st.value
                color: st.theme.fg
                font { family: st.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: st.label
                color: st.theme.fg1
                font { family: st.theme.font; pixelSize: 10 }
            }
        }
    }
}
