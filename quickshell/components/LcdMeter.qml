import QtQuick

// A segmented LCD level meter: `segments` blocks, lit up to `value` (0..1),
// the rest faintly drawn.
Item {
    id: m
    property real value: 0
    property int col: 0
    property int row: 0
    property int segments: 16
    property int segW: 2           // dots per segment
    property int gapW: 1
    property int rows: 5
    property real cell: parent && parent.cell !== undefined ? parent.cell : 2.4
    x: col * cell; y: row * cell
    width: segments * (segW + gapW) * cell; height: rows * cell
    Repeater {
        model: m.segments
        Rectangle {
            required property int index
            x: index * (m.segW + m.gapW) * m.cell
            width: m.segW * m.cell; height: m.rows * m.cell
            color: Qt.rgba(1, 1, 1, index < Math.round(m.value * m.segments) ? 1 : 0.18)
        }
    }
}
