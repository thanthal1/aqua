import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// Tiny weather mascot: Drip, a water droplet who dresses for the weather.
// Sunglasses in the sun, an umbrella in the rain, a scarf in the snow,
// asleep at night. Click to make Drip jump.
Gadget {
    id: g
    name: "mascot"
    width: 150; height: 196
    glass: false
    readonly property string k: Daylight.isNight ? "night" : Weather.kind
    property real hop: 0
    Item {
        id: drip
        width: 90; height: 110
        anchors.horizontalCenter: parent.horizontalCenter
        y: 50 - g.hop
        SequentialAnimation on scale { running: Theme.desktopAmbient && g.k !== "night"; loops: Animation.Infinite
            NumberAnimation { to: 1.04; duration: 900; easing.type: Easing.InOutSine } NumberAnimation { to: 0.97; duration: 900; easing.type: Easing.InOutSine } }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 2; strokeColor: "white"
                fillGradient: LinearGradient { x1: 20; y1: 0; x2: 70; y2: 110
                    GradientStop { position: 0; color: Theme.ice } GradientStop { position: 0.5; color: Theme.aqua } GradientStop { position: 1; color: Theme.ocean } }
                startX: 45; startY: 0
                PathCubic { x: 88; y: 72; control1X: 55; control1Y: 25; control2X: 88; control2Y: 45 }
                PathArc { x: 2; y: 72; radiusX: 43; radiusY: 38 }
                PathCubic { x: 45; y: 0; control1X: 2; control1Y: 45; control2X: 35; control2Y: 25 }
            }
        }
        Rectangle { x: 22; y: 40; width: 16; height: 30; radius: Theme.r(8); rotation: 20; color: Qt.rgba(1, 1, 1, 0.6) }
        // eyes
        Row {
            x: 26; y: 62; spacing: 18
            Repeater { model: 2
                Rectangle { width: 10; height: g.k === "night" ? 3 : 13; radius: Theme.r(5); color: "#0A2540"
                    Rectangle { x: 2; y: 2; width: 4; height: 4; radius: Theme.r(2); color: "white"; visible: g.k !== "night" } } }
        }
        // mouth
        Rectangle { x: 38; y: 84; width: 14; height: g.k === "rain" || g.k === "storm" ? 4 : 7; radius: Theme.r(4); color: "#0A2540" }
        // sunglasses
        Row { visible: g.k === "sun"; x: 20; y: 58; spacing: 4
            Repeater { model: 2; Rectangle { width: 22; height: 14; radius: Theme.r(6); color: "#0A2540"; Rectangle { x: 3; y: 2; width: 8; height: 4; radius: Theme.r(2); color: Qt.rgba(1, 1, 1, 0.5) } } } }
        // scarf
        Rectangle { visible: g.k === "snow"; x: 8; y: 96; width: 74; height: 12; radius: Theme.r(6); color: Theme.coral }
        Text { visible: g.k === "night"; x: 70; y: 20; text: "z z"; font.pixelSize: 16; color: "white"; font.family: Theme.fontDisplay }
    }
    // umbrella
    Text { visible: g.k === "rain" || g.k === "storm"; anchors.horizontalCenter: parent.horizontalCenter; y: 0; text: "☂️"; font.pixelSize: 52 }
    Text { visible: g.k === "cloud" || g.k === "partly"; x: 6; y: 8; text: "☁️"; font.pixelSize: 34 }
    TapHandler { onTapped: { hopAnim.restart(); Sound.play("bubble") } }
    SequentialAnimation { id: hopAnim
        NumberAnimation { target: g; property: "hop"; to: 30; duration: 220; easing.type: Easing.OutQuad }
        NumberAnimation { target: g; property: "hop"; to: 0; duration: 500; easing.type: Easing.OutBounce } }

    // pedestal with Drip's nameplate
    AeroBody {
        z: -1
        x: 10; y: g.height - 40; width: g.width - 20; height: 38
        kind: "pod"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.4)
        specularHeight: 0.45
        AeroLcd {
            id: lcd
            x: 22; y: 7; width: parent.width - 44; height: 24
            bezel: 4; radius: Theme.r(8); cell: 1.3; pad: 4; glare: false
            LcdMarquee { col: 0; row: 1; cols: lcd.cols
                text: "DRIP: " + (({ sun: "SUNNY VIBES!", partly: "BIT CLOUDY", cloud: "GREY DAY", rain: "SPLASHY!", storm: "YIKES!", snow: "BRRR", night: "SLEEPING..." })[g.k] || "HI!") }
        }
    }
}
