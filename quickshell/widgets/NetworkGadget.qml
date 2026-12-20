import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// AquaLink: a glossy capsule router with two antennas whose tips flicker
// with traffic. LCD: network name, live down/up rates and a traffic graph.
Gadget {
    id: g
    name: "network"
    width: 262; height: 172
    glass: false
    readonly property real peak: Math.max(2048, ...(Net.rxHistory.length ? Net.rxHistory : [0]))
    readonly property bool busy: Net.rxRate + Net.txRate > 4096
    Repeater {
        model: 2
        Item {
            required property int index
            x: index ? g.width * 0.78 : g.width * 0.18; y: 0
            width: 16; height: 54
            Rectangle {
                x: 6; y: 8; width: 5; height: 46; radius: Theme.r(2.5)
                rotation: index ? 8 : -8; transformOrigin: Item.Bottom
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Theme.ocean } GradientStop { position: 0.5; color: Qt.lighter(Theme.accent, 1.4) } GradientStop { position: 1; color: Theme.deep } }
            }
            GlossOrb {
                x: index ? 8 : -2; y: 0; width: 13; height: 13
                color: Net.connected ? Theme.lime : Theme.coral
                sound: ""; halo: false; mouseArea.enabled: false
                opacity: 1
                SequentialAnimation on opacity { running: g.busy && Theme.animate; loops: Animation.Infinite
                    NumberAnimation { to: 0.35; duration: 140 + index * 60 } NumberAnimation { to: 1; duration: 140 + index * 60 } }
            }
        }
    }
    AeroBody {
        y: 40; width: parent.width; height: parent.height - 40
        kind: "capsule"
        color: Theme.mix(Theme.accent, Theme.mint, 0.3)
        light: Qt.lighter(Theme.mint, 1.4)
        specularHeight: 0.42; specularInset: 0.12
        AeroLcd {
            id: lcd
            x: parent.width * 0.11; y: parent.height * 0.15
            width: parent.width * 0.78; height: parent.height * 0.70
            radius: Theme.r(14); cell: 1.8; pad: 7
            LcdMeter { col: lcd.cols - 15; row: 1; rows: 5; segments: 5; segW: 2; value: Net.signal / 100 }
            LcdMarquee { col: 1; row: 0; cols: lcd.cols - 18; text: Net.connected ? (Net.ssid || Net.kind) : "OFFLINE" }
            LcdText { col: 1; row: 9; text: "↓" + Net.human(Net.rxRate) }
            LcdText { col: 1; row: 17; level: 0.7; text: "↑" + Net.human(Net.txRate) }
            LcdBars { col: 58; row: 9; cols: lcd.cols - 59; rows: lcd.rows - 9; values: Net.rxHistory.map(v => v / g.peak) }
        }
    }
}
