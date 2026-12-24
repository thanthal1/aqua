import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// AquaSound: a glossy speaker dock. Two grilles with woofers that thump
// with the bass, and a dot-matrix equaliser in the middle.
Gadget {
    id: g
    name: "visualizer"
    width: 384; height: 150
    glass: false
    // the woofers follow the lowest third of the spectrum
    readonly property var bass: AudioBars.bars(6)
    readonly property real thump: Math.min(1, (bass[0] + bass[1]) * 0.6)
    readonly property bool wanted: visible && !Ui.desktopCovered
    onWantedChanged: wanted ? AudioBars.use("visualizer") : AudioBars.unuse("visualizer")
    Component.onCompleted: if (wanted) AudioBars.use("visualizer")
    Component.onDestruction: AudioBars.unuse("visualizer")
    AeroBody {
        anchors.fill: parent
        kind: "pod"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.5)
        specularHeight: 0.38; specularInset: 0.1
        Repeater {
            model: 2
            Item {
                required property int index
                width: 104; height: 104
                x: index ? parent.width - width - 22 : 22; y: (parent.height - height) / 2
                // grille
                Rectangle {
                    anchors.fill: parent; radius: Theme.r(width / 2)
                    gradient: Gradient { GradientStop { position: 0; color: "#072A5E" } GradientStop { position: 1; color: "#1D6FC8" } }
                    border.width: 3; border.color: "#E6F6FF"
                }
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d"); c.reset()
                        const r = width / 2 - 6
                        c.fillStyle = "rgba(0,10,30,0.55)"
                        for (let y = -r; y <= r; y += 5)
                            for (let x = -r + ((y / 5) % 2 ? 2.5 : 0); x <= r; x += 5)
                                if (x * x + y * y < r * r) { c.beginPath(); c.arc(width / 2 + x, height / 2 + y, 1.3, 0, Math.PI * 2); c.fill() }
                    }
                }
                // woofer cone
                Rectangle {
                    anchors.centerIn: parent
                    width: 56; height: 56; radius: Theme.r(28)
                    scale: 1 + g.thump * 0.14
                    Behavior on scale { NumberAnimation { duration: 60 } }
                    gradient: Gradient { GradientStop { position: 0; color: "#8FD8FF" } GradientStop { position: 0.5; color: "#1F7FD8" } GradientStop { position: 1; color: "#0A3F8E" } }
                    border.width: 3; border.color: "#DCEFFF"
                    Rectangle { anchors.centerIn: parent; width: 20; height: 20; radius: Theme.r(10)
                        gradient: Gradient { GradientStop { position: 0; color: "#FFFFFF" } GradientStop { position: 1; color: "#7FC6F0" } } }
                }
            }
        }
        AeroLcd {
            id: lcd
            x: 136; y: 22; width: parent.width - 272; height: parent.height - 44
            radius: Theme.r(14); cell: 1.8; pad: 6
            LcdText { col: 1; row: 0; level: 0.7; text: Media.playing ? "♪ " + Math.round(Audio.volume * 100) : "♪ IDLE" }
            Spectrum { x: lcd.cell; y: 10 * lcd.cell; width: (lcd.cols - 2) * lcd.cell; height: (lcd.rows - 10) * lcd.cell; bars: 12; gap: lcd.cell; onDesktop: true }
        }
    }
}
