import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Moon dial: an indigo plastic disc with a deep-space window showing
// tonight's phase, and an LCD strip naming it.
Gadget {
    id: g
    name: "moon"
    width: 170; height: 204
    glass: false
    readonly property real phase: {
        const ref = Date.UTC(2000, 0, 6, 18, 14)
        const syn = 29.530588853 * 86400000
        return ((Daylight.now.getTime() - ref) % syn + syn) % syn / syn
    }
    readonly property string phaseName: phase < 0.03 || phase > 0.97 ? "New moon" : phase < 0.22 ? "Waxing crescent" : phase < 0.28 ? "First quarter"
        : phase < 0.47 ? "Waxing gibbous" : phase < 0.53 ? "Full moon" : phase < 0.72 ? "Waning gibbous" : phase < 0.78 ? "Last quarter" : "Waning crescent"
    AeroBody {
        width: 170; height: 170
        kind: "disc"
        color: "#3557B8"; light: "#A9B8F6"; shade: "#14215E"
        specularHeight: 0.3; specularInset: 0.16
    }
    Rectangle {
        x: 25; y: 25; width: 120; height: 120; radius: Theme.r(60)
        gradient: Gradient { GradientStop { position: 0; color: "#020A24" } GradientStop { position: 1; color: "#0E2A66" } }
        border.width: 4; border.color: "#E6F0FF"
        Repeater {
            model: 14
            Rectangle {
                required property int index
                x: 14 + (index * 37) % 92; y: 12 + (index * 53) % 92
                width: index % 4 ? 1.5 : 2.5; height: width; radius: Theme.r(width / 2); color: "white"
                opacity: 0.4 + (index % 3) * 0.2
            }
        }
    }
    Canvas {
        id: moon
        x: 37; y: 37; width: 96; height: 96
        onPaint: {
            const c = getContext("2d"); c.reset()
            const r = width / 2 - 2, cx = width / 2, cy = height / 2
            const p = g.phase
            const lit = "#F4FBFF", dark = "rgba(10,40,70,0.9)"
            c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.fillStyle = dark; c.fill()
            // lit half: right side while waxing, left while waning
            c.beginPath()
            if (p < 0.5) c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, false)
            else c.arc(cx, cy, r, Math.PI / 2, 3 * Math.PI / 2, false)
            c.closePath(); c.fillStyle = lit; c.fill()
            // terminator ellipse: adds light when gibbous, removes it when crescent
            const w = Math.abs(Math.cos(p * 2 * Math.PI)) * r
            const gibbous = p > 0.25 && p < 0.75
            c.beginPath(); c.ellipse(cx - w, cy - r, w * 2, r * 2)
            c.fillStyle = gibbous ? lit : dark; c.fill()
            c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.strokeStyle = "rgba(230,250,255,0.9)"; c.lineWidth = 2; c.stroke()
        }
        Component.onCompleted: requestPaint()
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#E6FAFF"; shadowBlur: 0.8; shadowVerticalOffset: 0 }
    }
    Rectangle {
        x: 38; y: 30; width: 94; height: 46; radius: Theme.r(23)
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.38) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) } }
    }
    AeroLcd {
        id: lcd
        x: 10; y: 164; width: 150; height: 38
        bezel: 5; radius: Theme.r(10); cell: 1.5; pad: 5
        screenTop: "#1A1F6E"; screenBottom: "#3F5BD0"
        LcdMarquee { col: 0; row: 1; cols: lcd.cols; text: g.phaseName + " " + Math.round((1 - Math.cos(g.phase * 2 * Math.PI)) * 50) + "%" }
    }
}
