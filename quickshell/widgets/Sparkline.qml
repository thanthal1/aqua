import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// A soft area graph with a glowing line.
Canvas {
    id: sk
    property var values: []
    property real maxValue: 0     // 0 = auto
    property color c: Theme.accent
    onValuesChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d"); ctx.reset()
        const v = values || []
        if (v.length < 2) return
        const m = maxValue > 0 ? maxValue : Math.max(1, ...v) * 1.15
        const step = width / (v.length - 1)
        ctx.beginPath(); ctx.moveTo(0, height)
        for (let i = 0; i < v.length; i++) ctx.lineTo(i * step, height - v[i] / m * height)
        ctx.lineTo(width, height); ctx.closePath()
        const g = ctx.createLinearGradient(0, 0, 0, height)
        g.addColorStop(0, Qt.rgba(sk.c.r, sk.c.g, sk.c.b, 0.55)); g.addColorStop(1, Qt.rgba(sk.c.r, sk.c.g, sk.c.b, 0.02))
        ctx.fillStyle = g; ctx.fill()
        ctx.beginPath()
        for (let i = 0; i < v.length; i++) { const y = height - v[i] / m * height; i ? ctx.lineTo(i * step, y) : ctx.moveTo(0, y) }
        ctx.strokeStyle = "white"; ctx.lineWidth = 1.6; ctx.stroke()
    }
}
