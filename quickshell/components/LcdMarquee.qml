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
    // waits 1.6 s, runs to its end, waits 1.2 s
    readonly property real run: (overflow + 4) / dotsPerSecond * 1000
    readonly property int off: overflow > 0 ? Math.round(Math.max(0, Math.min(1, (roll.at * roll.period - 1600) / run)) * (overflow + 4)) : 0
    Loop { id: roll; on: mq.overflow > 0 && Theme.desktopAmbient && mq.visible; period: 2800 + mq.run }
    LcdText { id: t; text: mq.text; px: mq.px; level: mq.level; cell: mq.cell; col: -mq.off }
    onTextChanged: roll.at = 0
}
