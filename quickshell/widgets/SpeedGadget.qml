import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Speedometer: a round plastic gauge with a recessed blue dial, a log
// scale from 1 KB/s to 100 MB/s, a sprung coral needle and an LCD readout.
Gadget {
    id: g
    name: "speed"
    width: 206; height: 206
    glass: false
    readonly property real total: Net.rxRate + Net.txRate
    readonly property real frac: total < 1024 ? 0 : Math.min(1, Math.log10(total / 1024) / 5)
    readonly property real cx: 103
    readonly property real cy: 103
    AeroBody {
        anchors.fill: parent
        kind: "disc"
        color: Theme.mix(Theme.ocean, Theme.accent, 0.35)
        specularHeight: 0.28; specularInset: 0.16
    }
    // white bezel + dial
    Rectangle {
        x: g.cx - 80; y: g.cy - 80; width: 160; height: 160; radius: Theme.r(80)
        gradient: Gradient { GradientStop { position: 0; color: "#FFFFFF" } GradientStop { position: 0.5; color: "#D5EEFC" } GradientStop { position: 1; color: "#F0FAFF" } }
    }
    Rectangle {
        x: g.cx - 73; y: g.cy - 73; width: 146; height: 146; radius: Theme.r(73)
        gradient: Gradient { GradientStop { position: 0; color: "#06307E" } GradientStop { position: 1; color: "#2A8CEB" } }
        Rectangle { anchors.fill: parent; radius: Theme.r(width / 2); color: "transparent"; border.width: 6; border.color: Qt.rgba(0, 0.03, 0.15, 0.4) }
    }
    // lit arc up to the needle
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 6; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            strokeColor: Qt.rgba(0.75, 0.93, 1, 0.16)
            PathAngleArc { centerX: g.cx; centerY: g.cy; radiusX: 60; radiusY: 60; startAngle: 150; sweepAngle: 240 }
        }
        ShapePath {
            strokeWidth: 6; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            strokeColor: g.frac > 0.8 ? Theme.coral : Theme.lime
            PathAngleArc { centerX: g.cx; centerY: g.cy; radiusX: 60; radiusY: 60; startAngle: 150; sweepAngle: Math.max(0.5, 240 * g.frac) }
        }
    }
    Repeater {
        model: 11
        Rectangle {
            required property int index
            readonly property bool major: index % 2 === 0
            x: g.cx - width / 2; y: g.cy - 70
            width: major ? 3 : 1.5; height: major ? 9 : 5; radius: Theme.r(1)
            color: Qt.rgba(0.85, 0.96, 1, major ? 0.95 : 0.6)
            transform: Rotation { origin.x: width / 2; origin.y: 70; angle: -120 + index * 24 }
        }
    }
    Repeater {
        model: ["1K", "10K", "100K", "1M", "10M", "100M"]
        Text {
            required property var modelData
            required property int index
            readonly property real a: (-120 + index * 48) * Math.PI / 180
            text: modelData
            font.family: Theme.fontUi; font.weight: Font.Bold; font.pixelSize: 8
            color: "#CFF3FF"
            x: g.cx + Math.sin(a) * 47 - width / 2
            y: g.cy - Math.cos(a) * 47 - height / 2
        }
    }
    Rectangle {
        x: g.cx - 2; y: g.cy - 62
        width: 4; height: 72; radius: Theme.r(2)
        color: Theme.coral
        antialiasing: true
        transform: Rotation { origin.x: 2; origin.y: 62; angle: -120 + 240 * g.frac
            Behavior on angle { SpringAnimation { spring: 2.5; damping: 0.16 } } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.coral; shadowBlur: 0.5; shadowVerticalOffset: 0 }
    }
    GlossOrb { width: 18; height: 18; x: g.cx - 9; y: g.cy - 9; color: "#E8F6FF"; color2: "#8FB6D0"; sound: ""; halo: false; mouseArea.enabled: false }
    AeroLcd {
        id: lcd
        x: g.cx - 44; y: g.cy + 26; width: 88; height: 30
        bezel: 4; radius: Theme.r(8); cell: 1.5; pad: 5; glare: false
        LcdText { col: Math.max(0, Math.floor((lcd.cols - dotsWide) / 2)); row: 0; text: Net.human(g.total) }
    }
    // dial glass
    Rectangle {
        x: g.cx - 60; y: g.cy - 72; width: 120; height: 60; radius: Theme.r(30)
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.32) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) } }
    }
}
