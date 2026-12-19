import QtQuick
import "LcdIcons.js" as I

// A dot-art icon for an AeroLcd (sun, cloud, partly, rain, storm, snow,
// night), drawn on the dot grid at `px` dots per pixel.
Item {
    id: ic
    property string name: "sun"
    property int px: 1
    property real level: 1
    property int col: 0
    property int row: 0
    property real cell: parent && parent.cell !== undefined ? parent.cell : 2.4
    readonly property var bmp: I.icons[name] || I.icons.cloud
    x: col * cell; y: row * cell
    width: 13 * px * cell; height: bmp.length * px * cell
    Canvas {
        id: cv
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d"); c.reset()
            c.fillStyle = Qt.rgba(1, 1, 1, ic.level)
            const d = ic.cell * ic.px
            for (let y = 0; y < ic.bmp.length; y++)
                for (let x = 0; x < ic.bmp[y].length; x++)
                    if (ic.bmp[y][x] === "#") c.fillRect(x * d, y * d, d, d)
        }
    }
    onNameChanged: cv.requestPaint()
    onCellChanged: cv.requestPaint()
}
