import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// Living globe: a procedural Earth lit by the real sun position, clouds
// drifting, city lights on the night side. Drag horizontally to spin it.
Gadget {
    id: g
    name: "globe"
    width: 204; height: 252
    glass: false
    property real t: 0
    property real userSpin: 0
    NumberAnimation on t { from: 0; to: 100000; duration: 100000000; loops: Animation.Infinite; running: Theme.desktopAmbient }
    readonly property real utcHours: Daylight.now.getUTCHours() + Daylight.now.getUTCMinutes() / 60
    readonly property real doy: Math.floor((Daylight.now - new Date(Daylight.now.getFullYear(), 0, 0)) / 86400000)
    // stand: base + stem
    AeroBody {
        x: 37; y: 214; width: 130; height: 38
        kind: "dome"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.4)
        specularHeight: 0.5
    }
    Rectangle {
        x: 97; y: 192; width: 10; height: 26; radius: Theme.r(3)
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#8FA9BE" } GradientStop { position: 0.45; color: "#FFFFFF" } GradientStop { position: 1; color: "#6D889E" } }
    }
    ShaderEffect {
        id: globe
        width: 164; height: 164
        x: 20; y: 20
        property real time: g.t * 10
        // starts facing your own longitude (from the UTC offset), then turns slowly
        property real spin: -Daylight.now.getTimezoneOffset() / 4 * Math.PI / 180 + g.t * 0.005 + g.userSpin
        property real sunLon: (12 - g.utcHours) * 15 * Math.PI / 180
        property real sunLat: -23.44 * Math.cos(2 * Math.PI / 365 * (g.doy + 10)) * Math.PI / 180
        fragmentShader: Qt.resolvedUrl("shaders/globe.frag.qsb")
        DragHandler { target: null; xAxis.enabled: true; yAxis.enabled: false
            property real last: 0
            onActiveTranslationChanged: { g.userSpin -= (activeTranslation.x - last) * 0.01; last = activeTranslation.x }
            onActiveChanged: last = 0 }
    }

    // chrome meridian ring, tilted with the axis
    Shape {
        x: 0; y: 0; width: 204; height: 204
        rotation: 23.4
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 7; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            strokeColor: "#D6E4EE"
            PathAngleArc { centerX: 102; centerY: 102; radiusX: 92; radiusY: 92; startAngle: 100; sweepAngle: 250 }
        }
        ShapePath {
            strokeWidth: 2; capStyle: ShapePath.RoundCap; fillColor: "transparent"
            strokeColor: "#FFFFFF"
            PathAngleArc { centerX: 101; centerY: 100; radiusX: 92; radiusY: 92; startAngle: 120; sweepAngle: 200 }
        }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0.15, 0.35, 0.5); shadowBlur: 0.3; shadowVerticalOffset: 2 }
    }
}
