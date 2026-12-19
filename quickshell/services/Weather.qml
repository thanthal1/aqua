pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Live weather from wttr.in (no API key). Location is settings.weatherLocation,
// or wttr.in's own IP guess when empty. Drives the weather gadget, the mascot,
// and the weather-reactive wallpaper (rain, clouds, sunrise/sunset).
Singleton {
    id: w

    property bool ready: false
    property string location: ""
    property real tempC: 0
    property real feelsC: 0
    property int code: 113
    property string description: "Clear"
    property int humidity: 0
    property real windKph: 0
    property int sunriseMin: 6 * 60 + 30
    property int sunsetMin: 19 * 60
    property var forecast: []   // [{day, maxC, minC, code}]

    readonly property bool imperial: Config.data.units === "imperial"
    function fmt(c) { return Math.round(imperial ? c * 9 / 5 + 32 : c) + "°" }
    readonly property string temp: fmt(tempC)

    // wttr/WWO condition codes -> our categories
    readonly property string kind: classify(code)
    function classify(c) {
        if ([113].includes(c)) return "sun"
        if ([116].includes(c)) return "partly"
        if ([119, 122, 143, 248, 260].includes(c)) return "cloud"
        if ([200, 386, 389, 392, 395].includes(c)) return "storm"
        if ([179, 182, 185, 227, 230, 281, 284, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c)) return "snow"
        return "rain"
    }
    readonly property real rain: kind === "rain" ? 1 : kind === "storm" ? 1 : 0
    readonly property real cloudiness: ({ sun: 0.1, partly: 0.45, cloud: 0.85, rain: 0.9, storm: 1, snow: 0.8 })[kind]
    readonly property string glyph: ({ sun: "󰖙", partly: "󰖕", cloud: "󰖐", rain: "󰖗", storm: "󰖓", snow: "󰖘" })[kind]

    function parseClock(s) {
        const m = /(\d+):(\d+)\s*(AM|PM)/i.exec(s || "")
        if (!m) return -1
        let h = parseInt(m[1]) % 12
        if (m[3].toUpperCase() === "PM") h += 12
        return h * 60 + parseInt(m[2])
    }

    function refresh() { if (!proc.running) proc.running = true }

    Process {
        id: proc
        command: ["curl", "-fsS", "--max-time", "15",
                  "https://wttr.in/" + encodeURIComponent(Config.data.weatherLocation) + "?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text)
                    const cur = j.current_condition[0]
                    w.tempC = parseFloat(cur.temp_C)
                    w.feelsC = parseFloat(cur.FeelsLikeC)
                    w.code = parseInt(cur.weatherCode)
                    w.description = cur.weatherDesc[0].value
                    w.humidity = parseInt(cur.humidity)
                    w.windKph = parseFloat(cur.windspeedKmph)
                    const area = j.nearest_area && j.nearest_area[0]
                    w.location = area ? area.areaName[0].value : ""
                    const astro = j.weather[0].astronomy[0]
                    const sr = w.parseClock(astro.sunrise), ss = w.parseClock(astro.sunset)
                    if (sr > 0) w.sunriseMin = sr
                    if (ss > 0) w.sunsetMin = ss
                    w.forecast = j.weather.map(d => ({
                        date: d.date, maxC: parseFloat(d.maxtempC), minC: parseFloat(d.mintempC),
                        code: parseInt(d.hourly[4] ? d.hourly[4].weatherCode : 113)
                    }))
                    w.ready = true
                } catch (e) { console.warn("aqua weather: bad reply", e) }
            }
        }
    }

    Timer { interval: 20 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: w.refresh() }
    Connections { target: Config.data; function onWeatherLocationChanged() { w.refresh() } }
}
