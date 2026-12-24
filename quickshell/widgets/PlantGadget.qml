import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// The digital plant: grows a leaf pair for every few hours you spend at
// the desk, flowers once mature, wilts when thirsty (click to water),
// sways in the breeze and sleeps (leaves fold) at night.
Gadget {
    id: g
    name: "plant"
    width: 176; height: 262
    glass: false
    readonly property real droop: (1 - Garden.health) * 22 + (Daylight.isNight ? 8 : 0)
    property real sway: 0
    SequentialAnimation on sway { running: Theme.desktopAmbient; loops: Animation.Infinite
        NumberAnimation { to: 3; duration: 2400; easing.type: Easing.InOutSine }
        NumberAnimation { to: -3; duration: 2400; easing.type: Easing.InOutSine } }
    // saucer
    AeroBody {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 128; height: 18
        kind: "pod"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.5)
        specularHeight: 0.5
    }
    // pot
    Item {
        id: pot
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 10
        width: 100; height: 76
        AeroBody {
            anchors.fill: parent
            kind: "pot"
            color: Theme.mix(Theme.accent, Theme.ocean, 0.3)
            specularHeight: 0.35; specularInset: 0.1
            AeroLcd {
                id: lcd
                x: 22; y: 26; width: 56; height: 28
                bezel: 4; radius: Theme.r(7); cell: 1.4; pad: 4; glare: false
                LcdText { col: Math.max(0, Math.floor((lcd.cols - dotsWide) / 2)); row: 1
                    text: Garden.thirst > 0.5 ? "THIRST" : "♥" + Math.round(Garden.growth * 100) + "%" }
            }
        }
        // the rim
        AeroBody {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -8; width: parent.width + 10; height: 16
            kind: "capsule"
            color: Theme.mix(Theme.accent, Theme.ocean, 0.2)
            shadow: false; specularHeight: 0.6
        }
    }
    // stem + leaves
    Item {
        id: stem
        anchors.horizontalCenter: pot.horizontalCenter
        anchors.bottom: pot.top
        width: 6
        height: 30 + Garden.growth * 120
        Behavior on height { NumberAnimation { duration: 2000 } }
        transformOrigin: Item.Bottom
        rotation: g.sway + g.droop * 0.3
        Rectangle { anchors.fill: parent; radius: Theme.r(3); gradient: Gradient { GradientStop { position: 0; color: Theme.lime } GradientStop { position: 1; color: "#2F8F4E" } } }
        Repeater {
            model: Garden.leaves
            Rectangle {
                required property int index
                readonly property bool isLeft: index % 2 === 0
                width: 34 - index * 1.2; height: 14; radius: Theme.r(7)
                y: stem.height - 12 - index * (stem.height - 20) / Math.max(1, Garden.leaves)
                x: isLeft ? -width + 3 : 3
                transformOrigin: isLeft ? Item.Right : Item.Left
                rotation: (isLeft ? 1 : -1) * (-25 + g.droop) + (isLeft ? 1 : -1) * g.sway
                gradient: Gradient { GradientStop { position: 0; color: Theme.lime } GradientStop { position: 1; color: Theme.mix(Theme.mint, "#2F8F4E", 0.4) } }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
                Rectangle { x: 4; y: 2; width: parent.width - 8; height: 4; radius: Theme.r(2); color: Qt.rgba(1, 1, 1, 0.55) }
            }
        }
        // flower
        Item {
            visible: Garden.flowering
            anchors.horizontalCenter: parent.horizontalCenter
            y: -18
            width: 36; height: 36
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    x: 12; y: 0; width: 12; height: 18; radius: Theme.r(6)
                    color: "#FFB0D0"; border.width: 1; border.color: "white"
                    transformOrigin: Item.Bottom
                    rotation: index * 60
                }
            }
            GlossOrb { x: 10; y: 10; width: 16; height: 16; color: Theme.sunGold; sound: ""; halo: false; mouseArea.enabled: false }
            RotationAnimation on rotation { running: Theme.desktopAmbient; loops: Animation.Infinite; from: 0; to: 360; duration: 30000 }
        }
    }
    AeroButton {
        x: parent.width - 34; y: parent.height - 64; width: 30; height: 30
        glyph: "󰖌"; glyphSize: 14; sound: "bubble"
        lit: Garden.thirst > 0.5
        onClicked: Garden.water()
        SequentialAnimation on scale { running: Garden.thirst > 0.85 && Theme.desktopAmbient; loops: Animation.Infinite
            NumberAnimation { to: 1.12; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
    }
}
