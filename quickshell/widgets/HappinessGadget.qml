import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components
import Quickshell.Services.UPower

// Mood orb: a plastic sphere that glows coral → gold → lime with the
// desktop's (unscientific) mood, a face inside, and an LCD saying why.
Gadget {
    id: g
    name: "happiness"
    width: 156; height: 202
    glass: false
    readonly property real score: {
        let s = 0.5
        s += (1 - Aquarium.avgHunger / 100) * 0.15
        s += Garden.health * 0.15
        s -= Sys.cpu * 0.15
        s += Weather.kind === "sun" ? 0.1 : Weather.kind === "storm" ? -0.1 : 0
        s += Math.min(0.1, Stats.bubblesPopped / 2000)
        const b = UPower.displayDevice
        if (b && b.isLaptopBattery && b.percentage < 0.2) s -= 0.15
        return Math.max(0, Math.min(1, s))
    }
    readonly property string face: score > 0.8 ? "😄" : score > 0.6 ? "😊" : score > 0.45 ? "🙂" : score > 0.3 ? "😐" : "😟"
    readonly property color mood: score > 0.6 ? Theme.mix(Theme.lime, Theme.mint, 0.3) : score > 0.4 ? Theme.sunGold : Theme.coral
    readonly property string why: Aquarium.mood === "hungry" ? "FISH ARE HUNGRY" : Garden.thirst > 0.5 ? "PLANT IS THIRSTY"
        : Sys.cpu > 0.7 ? "WORKING HARD" : Weather.kind === "sun" ? "SUN IS OUT" : "ALL IS WELL"
    AeroBody {
        x: 8; y: 0; width: 140; height: 140
        kind: "disc"
        color: g.mood
        specularHeight: 0.34; specularInset: 0.15
        Behavior on color { ColorAnimation { duration: 1500 } }
        Text {
            anchors.centerIn: parent; anchors.verticalCenterOffset: 6
            text: g.face; font.family: "Noto Color Emoji"; font.pixelSize: 54
            SequentialAnimation on rotation { running: Theme.desktopAmbient; loops: Animation.Infinite
                NumberAnimation { to: 6; duration: 1400; easing.type: Easing.InOutSine } NumberAnimation { to: -6; duration: 1400; easing.type: Easing.InOutSine } }
        }
    }
    AeroBody {
        x: 0; y: 128; width: g.width; height: 72
        kind: "dome"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.35)
        specularHeight: 0.4
        AeroLcd {
            id: lcd
            x: 12; y: 10; width: parent.width - 24; height: 52
            bezel: 5; radius: Theme.r(10); cell: 1.4; pad: 5
            LcdText { col: 1; row: 0; text: Math.round(g.score * 100) + "% HAPPY" }
            LcdMarquee { col: 1; row: 11; cols: lcd.cols - 2; level: 0.7; text: g.why }
        }
    }
}
