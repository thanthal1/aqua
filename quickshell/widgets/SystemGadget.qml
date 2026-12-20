import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// System monitor: a little CRT-shaped unit. Segmented CPU and RAM meters,
// temperature and uptime, and a scrolling CPU trace along the bottom. The
// LED turns coral and blinks when the machine is working hard.
Gadget {
    id: g
    name: "system"
    width: 262; height: 198
    glass: false
    function pct(v) { return String(Math.round(v * 100)).padStart(3, " ") + "%" }
    AeroBody {
        anchors.fill: parent
        kind: "tv"
        color: Theme.mix(Theme.teal, Theme.ocean, 0.45)
        light: Qt.lighter(Theme.accent, 1.5)
        specularHeight: 0.38
        AeroLcd {
            id: lcd
            x: parent.width * 0.075; y: parent.height * 0.08
            width: parent.width * 0.85; height: parent.height * 0.72
            radius: Theme.r(14); cell: 1.8; pad: 8; cushion: 0.2
            LcdText { col: 1; row: 1; text: "CPU" }
            LcdMeter { col: 21; row: 1; rows: 7; segments: 17; value: Sys.cpu }
            LcdText { col: lcd.cols - dotsWide - 1; row: 1; text: g.pct(Sys.cpu) }
            LcdText { col: 1; row: 11; text: "RAM" }
            LcdMeter { col: 21; row: 11; rows: 7; segments: 17; value: Sys.mem }
            LcdText { col: lcd.cols - dotsWide - 1; row: 11; text: g.pct(Sys.mem) }
            LcdText { col: 1; row: 21; level: 0.7; text: "TMP " + Math.round(Sys.temp) + "°C" }
            LcdText { col: lcd.cols - dotsWide - 1; row: 21; level: 0.7; text: "UP " + Math.floor(Sys.uptimeH) + "H" }
            LcdBars { col: 1; row: 31; cols: lcd.cols - 2; rows: lcd.rows - 31; values: Sys.cpuHistory }
        }
        AeroLed { x: parent.width * 0.12; y: parent.height * 0.875; color: Sys.cpu > 0.8 ? Theme.coral : "#5CFF6A"; blink: Sys.cpu > 0.8 }
        Text {
            x: (parent.width - width) / 2; y: parent.height * 0.855
            text: "AQUA SYSTEM"
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 10; font.letterSpacing: 2.5
            color: Theme.alpha(Theme.text, 0.32); style: Text.Sunken; styleColor: Qt.rgba(0, 0.1, 0.3, 0.35)
        }
    }
}
