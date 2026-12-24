import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Weather station: a domed plastic base station with an antenna whose tip
// glows the colour of the sky, a dot-matrix LCD with a big weather symbol,
// temperature, a scrolling conditions line and a three-day forecast.
Gadget {
    id: g
    name: "weather"
    width: 250; height: 232
    glass: false
    readonly property var sym: ({ sun: "☀", partly: "☁", cloud: "☁", rain: "☂", storm: "⚡", snow: "❄" })
    function s(kind, night) { return night && kind === "sun" ? "☾" : (sym[kind] || "☁") }
    function dayName(d) { return new Date(d + "T12:00:00").toLocaleDateString(Qt.locale(), "ddd") }

    // antenna
    Rectangle {
        x: g.width * 0.80; y: 6; width: 4; height: 40; radius: Theme.r(2)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#9FB8CC" } GradientStop { position: 0.5; color: "#FFFFFF" } GradientStop { position: 1; color: "#7D98AE" } }
    }
    GlossOrb {
        x: g.width * 0.80 - 6; y: -2; width: 16; height: 16
        color: Weather.kind === "sun" ? Theme.sunGold : Weather.rain > 0 ? Theme.accent : Weather.kind === "snow" ? "#FFFFFF" : Theme.sky
        sound: ""; halo: true; mouseArea.enabled: false
        SequentialAnimation on opacity { running: Theme.desktopAmbient; loops: Animation.Infinite
            NumberAnimation { to: 0.55; duration: 1400 } NumberAnimation { to: 1; duration: 1400 } }
    }
    AeroBody {
        y: 30; width: parent.width; height: parent.height - 30
        kind: "dome"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.25)
        specularHeight: 0.36; specularInset: 0.1
        AeroLcd {
            id: lcd
            x: parent.width * 0.09; y: parent.height * 0.17
            width: parent.width * 0.82; height: parent.height * 0.64
            radius: Theme.r(14); cell: 1.8; pad: 8
            LcdIcon { col: 1; row: 0; px: 2; name: Daylight.isNight && Weather.kind === "sun" ? "night" : Weather.kind }
            LcdText { col: 30; row: 1; px: Weather.temp.length > 3 ? 2 : 3; text: Weather.ready ? Weather.temp : "--" }
            LcdText { col: lcd.cols - dotsWide - 1; row: 2; level: 0.55; text: "FEELS" }
            LcdText { col: lcd.cols - dotsWide - 1; row: 11; level: 0.85; text: Weather.fmt(Weather.feelsC) }
            LcdMarquee { col: 1; row: 26; cols: lcd.cols - 2
                text: Weather.description + "   HUM " + Weather.humidity + "%   WIND " + Math.round(Weather.windKph) + " KPH" }
            Repeater {
                model: Weather.forecast.slice(0, 3)
                LcdText {
                    required property var modelData
                    required property int index
                    col: 1 + index * Math.floor(lcd.cols / 3); row: 36; level: 0.6
                    text: g.dayName(modelData.date)
                }
            }
            Repeater {
                model: Weather.forecast.slice(0, 3)
                LcdText {
                    required property var modelData
                    required property int index
                    col: 1 + index * Math.floor(lcd.cols / 3); row: 45
                    text: g.s(Weather.classify(modelData.code), false) + Weather.fmt(modelData.maxC)
                }
            }
        }
        Text {
            x: (parent.width - width) / 2; y: parent.height * 0.855
            text: (Weather.location || "WEATHER").toUpperCase()
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 10; font.letterSpacing: 2.5
            color: Theme.alpha(Theme.text, 0.32); style: Text.Sunken; styleColor: Qt.rgba(0, 0.1, 0.3, 0.35)
        }
        AeroLed { x: parent.width * 0.13; y: parent.height * 0.875; on: Weather.ready; color: Weather.ready ? "#5CFF6A" : Theme.coral }
        AeroButton { width: 24; height: 24; x: parent.width * 0.84; y: parent.height * 0.835; glyph: "󰑐"; glyphSize: 12
            onClicked: Weather.refresh() }
    }
}
