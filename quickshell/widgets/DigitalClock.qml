import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// AquaClock: a glossy pod of a clock radio. Huge triple-size dot-matrix
// digits with a blinking colon, AM/PM and seconds, the date underneath,
// and a heartbeat LED.
Gadget {
    id: g
    name: "digitalClock"
    width: 300; height: 138
    glass: false
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date t: clock.date
    readonly property bool h24: Config.data.use24h
    readonly property int hr: h24 ? t.getHours() : (t.getHours() + 11) % 12 + 1
    function two(n) { return String(n).padStart(2, "0") }

    AeroBody {
        anchors.fill: parent
        kind: "pod"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.35)
        specularHeight: 0.42; specularInset: 0.1
        AeroLcd {
            id: lcd
            x: parent.width * 0.11; y: parent.height * 0.15
            width: parent.width * 0.78; height: parent.height * 0.70
            cushion: 0.35; radius: Theme.r(16); cell: 1.9; pad: 8
            LcdText { col: 1; row: 1; px: 3
                text: (g.hr < 10 && !g.h24 ? " " : "") + (g.h24 ? g.two(g.hr) : g.hr) + (g.t.getSeconds() % 2 ? " " : ":") + g.two(g.t.getMinutes()) }
            LcdText { col: lcd.cols - dotsWide - 1; row: 2; visible: !g.h24; text: g.t.getHours() < 12 ? "AM" : "PM" }
            LcdText { col: lcd.cols - dotsWide - 1; row: 12; level: 0.6; text: g.two(g.t.getSeconds()) }
            LcdText { col: 1; row: 26; level: 0.85; text: Qt.formatDate(g.t, "ddd d MMM") }
            LcdMeter { col: lcd.cols - 31; row: 27; segments: 10; segW: 2; rows: 5; value: g.t.getSeconds() / 60 }
        }
        AeroLed { x: parent.width * 0.935 - 4.5; y: parent.height * 0.5 - 4.5; color: Theme.lime; on: g.t.getSeconds() % 2 === 0 }
    }
}
