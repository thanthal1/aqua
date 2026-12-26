import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// The persistent aquarium. Each fish swims its own loop at its own pace,
// shows its name and mood on hover, and the whole tank is fed by clicking
// the food orb (pellets sink, fish perk up). State: ~/.local/state/aqua/aquarium.json
Gadget {
    id: g
    name: "aquarium"
    width: 336; height: 270
    glass: false
    Rectangle {
        id: tank
        anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 18; bottomMargin: 46 }
        radius: Theme.r(18)
        clip: true
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.alpha(Theme.aqua, 0.55) }
            GradientStop { position: 1; color: Theme.alpha(Theme.deep, 0.85) }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
        // light rays
        Repeater {
            model: 4
            Rectangle {
                required property int index
                x: 30 + index * 70; y: -20; width: 26; height: tank.height + 40
                rotation: 14
                gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.22) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) } }
                Loop { id: ray; on: Theme.desktopAmbient; period: 3600 + index * 800 }
                opacity: 1 - 0.7 * ray.wave
            }
        }
        // sand + plants
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 22; radius: Theme.r(10)
            gradient: Gradient { GradientStop { position: 0; color: "#F3E3B5" } GradientStop { position: 1; color: "#C9B27A" } } }
        Repeater {
            model: 5
            Rectangle {
                required property int index
                x: 14 + index * 62; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                width: 7; height: 40 + (index * 17) % 35; radius: Theme.r(4)
                color: index % 2 ? Theme.mint : Theme.lime
                transformOrigin: Item.Bottom
                Loop { id: sway; on: Theme.desktopAmbient; period: 3000 + index * 600; at: 0.25 }
                rotation: 16 * sway.wave - 8
            }
        }
        // the fish
        Repeater {
            model: Aquarium.fish
            Item {
                id: swimmer
                required property var modelData
                required property int index
                readonly property real hunger: Aquarium.hunger(modelData)
                readonly property bool sad: hunger > 75
                property real tx: Math.random() * (tank.width - 70)
                property real ty: 10 + Math.random() * (tank.height - 70)
                width: fish.width; height: fish.height
                // from where it was (fx, fy) to where it's going, easing in and out
                readonly property real gy: sad ? tank.height - 60 : ty
                property real fx: tx
                property real fy: gy
                property real gone: 1
                x: tx; y: gy
                onGyChanged: if (Theme.desktopAmbient) setOff(); else y = gy
                function setOff() { fx = x; fy = y; gone = 0 }
                function ease(p) { return 0.5 - 0.5 * Math.cos(Math.min(1, p) * Math.PI) }
                OnBeat {
                    on: Theme.desktopAmbient && swimmer.gone < 1; every: Theme.perf === "max" ? 1 : 2
                    onStepped: dt => {
                        swimmer.gone = Math.min(1, swimmer.gone + dt * swimmer.modelData.speed / 4.2)
                        swimmer.x = swimmer.fx + (swimmer.tx - swimmer.fx) * swimmer.ease(swimmer.gone)
                        swimmer.y = swimmer.fy + (swimmer.gy - swimmer.fy) * swimmer.ease(swimmer.gone * 4.2 / 3.6)
                    }
                }
                Fish {
                    id: fish
                    width: 46 * swimmer.modelData.size; height: 26 * swimmer.modelData.size
                    c1: swimmer.modelData.c1; c2: swimmer.modelData.c2
                    sad: swimmer.sad
                }
                Timer {
                    interval: 2500 + (swimmer.index * 977) % 3000; running: Theme.desktopAmbient; repeat: true
                    onTriggered: {
                        const nx = Math.random() * (tank.width - 70)
                        fish.facingLeft = nx < swimmer.tx
                        swimmer.tx = nx
                        swimmer.ty = 10 + Math.random() * (tank.height - 70)
                        swimmer.setOff()
                    }
                }
                MouseArea { id: fma; anchors.fill: parent; hoverEnabled: true }
                Rectangle {
                    visible: fma.containsMouse
                    y: -26; x: -10
                    width: tipLabel.implicitWidth + 14; height: 22; radius: Theme.r(11)
                    color: Theme.alpha(Theme.abyss, 0.8); border.width: 1; border.color: "white"
                    Label { id: tipLabel; anchors.centerIn: parent; size: 10
                        text: swimmer.modelData.name + " · " + swimmer.modelData.trait + " · " + (swimmer.sad ? "hungry!" : swimmer.hunger > 40 ? "peckish" : "happy") }
                }
            }
        }
        // falling food
        Repeater {
            id: pellets
            model: 0
            Rectangle {
                required property int index
                width: 5; height: 5; radius: Theme.r(2.5); color: "#E8A04A"
                x: 40 + (index * 37) % (tank.width - 80)
                NumberAnimation on y { from: 0; to: tank.height - 22; duration: 2600 + index * 90; easing.type: Easing.OutQuad }
                NumberAnimation on opacity { from: 1; to: 0; duration: 3200 + index * 90 }
            }
        }
        Timer { id: clearFood; interval: 3500; onTriggered: pellets.model = 0 }
        // bubbles
        Repeater {
            model: Theme.animate ? 6 : 0
            Image {
                required property int index
                source: "../assets/bubble.svg"; width: 8 + index % 3 * 4; height: width; sourceSize: Qt.size(32, 32)
                x: tank.width - 40 + (index % 2) * 10
                Loop { id: up; on: Theme.desktopAmbient; period: 3000 + index * 500; at: index / 6 }
                y: tank.height - (tank.height + 10) * up.at
            }
        }
    }
    // lid with its light strip
    AeroBody {
        x: 4; y: 4; width: parent.width - 8; height: 26
        kind: "rounded"; radius: Theme.r(12)
        color: Theme.mix(Theme.accent, Theme.ocean, 0.45)
        specularHeight: 0.55
        Rectangle {
            x: 30; y: parent.height - 7; width: parent.width - 60; height: 4; radius: Theme.r(2)
            color: "#E8FBFF"
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#BFF4FF"; shadowBlur: 0.8; shadowVerticalOffset: 0 }
        }
    }
    // cabinet base with a status LCD and the feeder key
    AeroBody {
        x: 4; y: parent.height - 52; width: parent.width - 8; height: 52
        kind: "rounded"; radius: Theme.r(16)
        color: Theme.mix(Theme.accent, Theme.ocean, 0.45)
        specularHeight: 0.45
        AeroLcd {
            id: lcd
            x: 14; y: 8; width: parent.width - 80; height: 36
            bezel: 5; radius: Theme.r(10); cell: 1.6; pad: 6
            LcdMarquee { col: 0; row: 1; cols: lcd.cols
                text: Aquarium.fish.length + " FISH  " + Aquarium.mood + "  FED " + Math.round(100 - Aquarium.avgHunger) + "%" }
        }
        AeroButton { width: 34; height: 34; x: parent.width - 52; y: 9; glyph: "󰩰"; glyphSize: 15; sound: "bubble"
            lit: Aquarium.mood === "hungry"
            onClicked: { Aquarium.feed(); pellets.model = 14; clearFood.restart() } }
    }
}
