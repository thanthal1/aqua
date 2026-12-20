import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// A pocket "pager": a glossy capsule with a three-line LCD that pages
// through a message, a next key and an LED. Used by the Quote and Fish
// Facts gadgets.
Item {
    id: pg
    property color color: Theme.accent
    property string header: ""
    property string message: ""
    property string mark: ""
    signal next()
    property int page: 0
    readonly property var lines: wrap(message.toUpperCase(), Math.max(8, Math.floor((lcd.cols - 1) / 6)))
    readonly property int pages: Math.max(1, Math.ceil(lines.length / 3))
    onMessageChanged: page = 0
    function wrap(t, n) {
        const out = []; let cur = ""
        for (const w of t.split(/\s+/)) {
            if (!w) continue
            if ((cur + " " + w).trim().length > n) { if (cur) out.push(cur); cur = w } else cur = (cur + " " + w).trim()
        }
        if (cur) out.push(cur)
        return out
    }
    Timer { interval: 4200; repeat: true; running: pg.visible && pg.pages > 1; onTriggered: pg.page = (pg.page + 1) % pg.pages }

    AeroBody {
        anchors.fill: parent
        kind: "capsule"
        color: pg.color
        specularHeight: 0.44; specularInset: 0.1
        AeroLcd {
            id: lcd
            x: parent.height * 0.32; y: parent.height * 0.13
            width: parent.width - parent.height * 0.32 - 62; height: parent.height * 0.74
            radius: Theme.r(14); cell: 1.7; pad: 7
            LcdText { col: 1; row: 0; level: 0.55; text: pg.header }
            LcdText { col: lcd.cols - dotsWide - 1; row: 0; level: 0.55; text: (pg.page + 1) + "/" + pg.pages }
            Repeater {
                model: 3
                LcdText {
                    required property int index
                    col: 1; row: 10 + index * 9
                    text: pg.lines[pg.page * 3 + index] || ""
                }
            }
        }
        AeroButton { width: 32; height: 32; x: parent.width - 50; y: parent.height * 0.30 - 4; glyph: "󰒭"; glyphSize: 14
            onClicked: { if (pg.page + 1 < pg.pages) pg.page++; else pg.next() } }
        AeroLed { x: parent.width - 38; y: parent.height * 0.72; color: Theme.lime; blink: true }
        Text {
            visible: pg.mark.length > 0
            x: parent.width - 58; y: parent.height * 0.80
            text: pg.mark
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 7; font.letterSpacing: 1.5
            color: Theme.alpha(Theme.text, 0.4)
        }
    }
}
