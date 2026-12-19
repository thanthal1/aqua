import QtQuick
import qs.core

// A line of LCD text that scrolls one dot at a time when it doesn't fit,
// the way a real player's track display does. Pauses at each end.
// `cols` is the visible width in dots.
Item {
    id: mq
    property string text: ""
    property int px: 1
    property real level: 1
    property int col: 0
    property int row: 0
    property int cols: 60
    property real cell: parent && parent.cell !== undefined ? parent.cell : 2.4
    property real dotsPerSecond: 14
    x: col * cell; y: row * cell
    width: cols * cell; height: 7 * px * cell
    clip: true
    readonly property int overflow: Math.max(0, t.dotsWide - cols)
    property int off: 0
    LcdText { id: t; text: mq.text; px: mq.px; level: mq.level; cell: mq.cell; col: -mq.off }
    SequentialAnimation {
        running: mq.overflow > 0 && Theme.animate && mq.visible
        loops: Animation.Infinite
        PauseAnimation { duration: 1600 }
        NumberAnimation { target: mq; property: "off"; from: 0; to: mq.overflow + 4; duration: (mq.overflow + 4) / mq.dotsPerSecond * 1000 }
        PauseAnimation { duration: 1200 }
        PropertyAction { target: mq; property: "off"; value: 0 }
    }
    onTextChanged: off = 0
}
