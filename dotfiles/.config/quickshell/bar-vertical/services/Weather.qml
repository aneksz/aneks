// services/Weather.qml
// Current conditions and a 7-day forecast from Open-Meteo (no API key),
// refreshed every 15 minutes. Same location as bar2 (Melbourne).
import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false

    property real latitude: -37.814
    property real longitude: 144.9633

    property bool ready: false
    property int temp: 0
    property int feels: 0
    property int humidity: 0
    property int wind: 0
    property int code: 0
    property bool isDay: true
    property string sunrise: ""
    property string sunset: ""
    property var days: []                // [{ date, max, min, code, rain }]
    property var hours: []               // next 24 h, every 3 h: [{ time: "15:00", temp, code, rain, day }]

    readonly property string description: describe(code)
    readonly property string icon: iconFor(code, isDay)

    function describe(c) {
        if (c === 0) return "Clear";
        if (c <= 2) return "Partly cloudy";
        if (c === 3) return "Overcast";
        if (c === 45 || c === 48) return "Fog";
        if (c >= 51 && c <= 57) return "Drizzle";
        if (c >= 61 && c <= 67) return "Rain";
        if (c >= 71 && c <= 77) return "Snow";
        if (c >= 80 && c <= 82) return "Showers";
        if (c >= 85 && c <= 86) return "Snow showers";
        if (c >= 95) return "Thunderstorm";
        return "";
    }

    // Material Symbols name for a WMO weather code
    function iconFor(c, day) {
        if (c === 0) return day ? "clear_day" : "clear_night";
        if (c <= 2) return day ? "partly_cloudy_day" : "partly_cloudy_night";
        if (c === 3) return "cloud";
        if (c === 45 || c === 48) return "foggy";
        if (c >= 51 && c <= 67) return "rainy";
        if (c >= 71 && c <= 77 || c === 85 || c === 86) return "weather_snowy";
        if (c >= 80 && c <= 82) return "rainy";
        if (c >= 95) return "thunderstorm";
        return "cloud";
    }

    Process {
        id: proc
        command: ["curl", "-s", "--max-time", "8",
            "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude + "&longitude=" + root.longitude +
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day" +
            "&hourly=temperature_2m,weather_code,precipitation_probability,is_day" +
            "&daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max,sunrise,sunset" +
            "&timezone=auto&forecast_days=7"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    const c = d.current, dl = d.daily;
                    root.temp = Math.round(c.temperature_2m);
                    root.feels = Math.round(c.apparent_temperature);
                    root.humidity = c.relative_humidity_2m;
                    root.wind = Math.round(c.wind_speed_10m);
                    root.code = c.weather_code;
                    root.isDay = c.is_day === 1;
                    root.sunrise = dl.sunrise[0].slice(11, 16);
                    root.sunset = dl.sunset[0].slice(11, 16);
                    root.days = dl.time.map((t, i) => ({
                        date: new Date(t + "T12:00:00"),
                        max: Math.round(dl.temperature_2m_max[i]),
                        min: Math.round(dl.temperature_2m_min[i]),
                        code: dl.weather_code[i],
                        rain: dl.precipitation_probability_max[i] ?? 0
                    }));
                    const h = d.hourly;
                    if (h) {
                        const now = c.time.slice(0, 13);          // "2026-11-29T15"
                        let start = h.time.findIndex(t => t.slice(0, 13) >= now);
                        if (start < 0) start = 0;
                        const hs = [];
                        for (let i = start; i < h.time.length && hs.length < 8; i += 3)
                            hs.push({
                                time: i === start ? "Now" : h.time[i].slice(11, 16),
                                temp: Math.round(h.temperature_2m[i]),
                                code: h.weather_code[i],
                                rain: h.precipitation_probability[i] ?? 0,
                                day: h.is_day[i] === 1
                            });
                        root.hours = hs;
                    }
                    root.ready = true;
                } catch (e) {
                    console.warn("weather: " + e);
                }
            }
        }
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
