import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Desk clock: a glossy plastic disc on two little feet, a white dial under
// a domed crystal, navy hands that spring into place each tick, a coral
// second hand.
Gadget {
    id: g
    name: "analogClock"
    width: 196; height: 212
    glass: false
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date t: clock.date
    readonly property real cx: 98
    readonly property real cy: 98

    Repeater {
        model: 2
        AeroBody {
            required property int index
            kind: "capsule"; width: 40; height: 18
            x: index ? 126 : 30; y: 186
            rotation: index ? -14 : 14
            color: Theme.ocean
        }
    }
    AeroBody {
        id: shell
        width: 196; height: 196
        kind: "disc"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.3)
        specularHeight: 0.3; specularInset: 0.14
    }
    // dial
    Rectangle {
        id: face
        width: 154; height: 154; radius: Theme.r(77)
        x: g.cx - 77; y: g.cy - 77
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.9)
        gradient: Gradient {
            GradientStop { position: 0; color: "#FFFFFF" }
            GradientStop { position: 0.6; color: "#EAF8FF" }
            GradientStop { position: 1; color: "#BFE3F7" }
        }
        // recess shadow under the rim
        Rectangle { anchors.fill: parent; radius: Theme.r(width / 2); color: "transparent"; border.width: 5; border.color: Qt.rgba(0, 0.2, 0.45, 0.16) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.64
            text: "AQUA"; font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 9; font.letterSpacing: 3
            color: Theme.alpha(Theme.ocean, 0.55)
        }
    }
    Repeater {
        model: 60
        Rectangle {
            required property int index
            readonly property bool major: index % 5 === 0
            x: g.cx - width / 2; y: g.cy - 70
            width: major ? 3.5 : 1.4; height: major ? 10 : 5; radius: Theme.r(1.5)
            color: major ? "#0B4A9A" : Theme.alpha("#0B4A9A", 0.45)
            transform: Rotation { origin.x: width / 2; origin.y: 70; angle: index * 6 }
        }
    }
    Repeater {
        model: [12, 3, 6, 9]
        Text {
            required property var modelData
            required property int index
            readonly property real a: index * Math.PI / 2
            text: modelData
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 17
            color: "#0B4A9A"
            x: g.cx + Math.sin(a) * 50 - width / 2
            y: g.cy - Math.cos(a) * 50 - height / 2
        }
    }
    component Hand: Rectangle {
        id: hand
        property real angle: 0
        property real len: 60
        property real tail: 10
        x: g.cx - width / 2; y: g.cy - len
        height: len + tail; radius: Theme.r(width / 2)
        antialiasing: true
        transform: Rotation { origin.x: hand.width / 2; origin.y: hand.len; angle: hand.angle
            Behavior on angle { SpringAnimation { spring: 3; damping: 0.22; modulus: 360 } } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0.15, 0.4, 0.5); shadowBlur: 0.25; shadowHorizontalOffset: 1.5; shadowVerticalOffset: 2 }
    }
    Hand { width: 7; len: 42; angle: (g.t.getHours() % 12) * 30 + g.t.getMinutes() * 0.5
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#3C8FE0" } GradientStop { position: 0.5; color: "#0B4A9A" } GradientStop { position: 1; color: "#062E66" } } }
    Hand { width: 5; len: 62; angle: g.t.getMinutes() * 6 + g.t.getSeconds() * 0.1
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#3C8FE0" } GradientStop { position: 0.5; color: "#0B4A9A" } GradientStop { position: 1; color: "#062E66" } } }
    Hand { width: 2; len: 66; tail: 18; color: Theme.coral; angle: g.t.getSeconds() * 6 }
    GlossOrb { width: 14; height: 14; x: g.cx - 7; y: g.cy - 7; color: Theme.coral; color2: "#B8402F"; sound: ""; halo: false; mouseArea.enabled: false }
    // domed crystal over the dial
    Rectangle {
        x: g.cx - 62; y: g.cy - 74
        width: 124; height: 66; radius: Theme.r(33)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.55) * Theme.glassGloss) }
            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.0) * Theme.glassGloss) }
        }
    }
}
