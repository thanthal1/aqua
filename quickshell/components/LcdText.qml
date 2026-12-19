import QtQuick
import "Lcd5x7.js" as F

// "Ink" for an AeroLcd, set in a real 5x7 dot-matrix character set and
// drawn exactly on the LCD's dot grid (one font pixel = `px` x `px` dots),
// so every letter comes out crisp, like a real character LCD.
// Place it with `col`/`row` (in dots), not x/y.
Item {
    id: t
    property string text: ""
    property int px: 1                // size multiplier: 1 = 7 dots tall
    property real level: 1            // brightness of the ink (half-lit segments < 1)
    property int col: 0
    property int row: 0
    property real cell: parent && parent.cell !== undefined ? parent.cell : 2.4
    property bool upper: true
    readonly property string shown: upper ? text.toUpperCase() : text
    readonly property int dotsWide: F.width(shown) * px
    x: col * cell; y: row * cell
    implicitWidth: dotsWide * cell
    implicitHeight: 7 * px * cell
    width: implicitWidth; height: implicitHeight

    Canvas {
        id: cv
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.fillStyle = Qt.rgba(1, 1, 1, t.level)
            const s = F.norm(t.shown), d = t.cell * t.px
            for (let i = 0; i < s.length; i++) {
                const g = F.glyphs[s[i]] || F.glyphs["?"]
                for (let cx = 0; cx < 5; cx++) {
                    const bits = g[cx]
                    if (!bits) continue
                    for (let ry = 0; ry < 7; ry++)
                        if (bits & (1 << ry)) c.fillRect((i * 6 + cx) * d, ry * d, d, d)
                }
            }
        }
    }
    onShownChanged: cv.requestPaint()
    onLevelChanged: cv.requestPaint()
    onCellChanged: cv.requestPaint()
    onPxChanged: cv.requestPaint()
    onWidthChanged: cv.requestPaint()
}
