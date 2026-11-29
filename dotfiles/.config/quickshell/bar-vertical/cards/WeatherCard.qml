// cards/WeatherCard.qml
// Current conditions and the week ahead.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var weather                 // services/Weather.qml

    spacing: 14
    width: 360

    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Text {
            text: root.weather.icon
            color: root.theme.accent
            font { family: "Material Symbols Outlined"; pixelSize: 52 }
        }
        ColumnLayout {
            spacing: 0
            Text {
                text: root.weather.ready ? root.weather.temp + "°" : "--"
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 34; weight: Font.Light; features: { "tnum": 1 } }
            }
            Text {
                text: root.weather.ready ? root.weather.description + " · feels " + root.weather.feels + "°" : "Loading…"
                color: root.theme.fg1
                font { family: root.theme.font; pixelSize: 12 }
            }
        }
    }

    component Stat: Rectangle {
        property var theme
        property string icon
        property string value
        Layout.fillWidth: true
        implicitHeight: 52
        radius: 12
        color: theme.surfaceAlt
        Column {
            anchors.centerIn: parent
            spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.parent.icon
                color: parent.parent.theme.fg1
                font { family: "Material Symbols Outlined"; pixelSize: 16 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.parent.value
                color: parent.parent.theme.fg
                font { family: parent.parent.theme.font; pixelSize: 11; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Stat { theme: root.theme; icon: "water_drop"; value: root.weather.humidity + "%" }
        Stat { theme: root.theme; icon: "air"; value: root.weather.wind + " km/h" }
        Stat { theme: root.theme; icon: "wb_twilight"; value: root.weather.sunrise }
        Stat { theme: root.theme; icon: "bedtime"; value: root.weather.sunset }
    }

    Column {
        Layout.fillWidth: true
        spacing: 2
        Repeater {
            model: root.weather.days
            RowLayout {
                required property var modelData
                required property int index
                width: parent.width
                height: 30
                spacing: 10
                Text {
                    Layout.preferredWidth: 46
                    text: index === 0 ? "Today" : Qt.formatDate(modelData.date, "ddd")
                    color: index === 0 ? root.theme.accent : root.theme.fg
                    font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                }
                Text {
                    text: root.weather.iconFor(modelData.code, true)
                    color: root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 18 }
                }
                Text {
                    Layout.preferredWidth: 40
                    text: modelData.rain > 0 ? modelData.rain + "%" : ""
                    color: root.theme.accent
                    font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: modelData.min + "°"
                    color: root.theme.fg1
                    font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
                }
                Text {
                    text: modelData.max + "°"
                    color: root.theme.fg
                    font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
            }
        }
    }
}
