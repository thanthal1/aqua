import QtQuick

// A dot-matrix bar graph for an AeroLcd: one column of dots per value
// (0..1), newest on the right. `peak` draws just the top dot (a trace).
Item {
    id: gr
    property var values: []
    property int col: 0
    property int row: 0
    property int cols: 30
    property int rows: 10
    property bool peak: false
    property real level: 1
    property real cell: parent && parent.cell !== undefined ? parent.cell : 2.4
    x: col * cell; y: row * cell
    width: cols * cell; height: rows * cell
    Canvas {
        id: cv
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d"); c.reset()
            const v = gr.values.slice(-gr.cols), off = gr.cols - v.length
            for (let i = 0; i < v.length; i++) {
                const h = Math.max(0, Math.min(gr.rows, Math.round(v[i] * gr.rows)))
                c.fillStyle = Qt.rgba(1, 1, 1, 0.16)
                c.fillRect((off + i) * gr.cell, (gr.rows - 1) * gr.cell, gr.cell, gr.cell)   // baseline
                if (h < 1) continue
                c.fillStyle = Qt.rgba(1, 1, 1, gr.level)
                if (gr.peak) c.fillRect((off + i) * gr.cell, (gr.rows - h) * gr.cell, gr.cell, gr.cell)
                else c.fillRect((off + i) * gr.cell, (gr.rows - h) * gr.cell, gr.cell, h * gr.cell)
            }
        }
    }
    onValuesChanged: cv.requestPaint()
    onCellChanged: cv.requestPaint()
}
