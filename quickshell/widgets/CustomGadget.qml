import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// A gadget built in the Gadget Studio (or imported from JSON). Its spec:
//
//   body    { kind: pod|capsule|rounded|tv|dome|pebble, color: "#rrggbb", size: s|m|l }
//   lines   up to 6, each { kind, text, command, interval, px }
//             text     shows `text`
//             command  shows `text` + the command's output (re-run every `interval` s)
//             meter    `text` + a bar from the output (0–100)
//             graph    `text` + a scrolling graph of the output (any number)
//   buttons up to 4 { glyph, label, command }: a key that runs the command
//   led     { command, match, color }: lit while the output contains `match`
//           (or, with no match, while the command succeeds)
//
// Commands run with `sh -c`. A gadget imported from someone else runs
// nothing until its commands are allowed in the Studio (spec.trusted).
// In the Studio's preview (`spec` set directly) nothing runs: lines show
// sample values instead.
Gadget {
    id: g
    name: "custom"
    glass: false

    property var spec: null    // set by the Studio preview; otherwise read from the store
    readonly property var inst: { GadgetStore.rev; return uid ? GadgetStore.get(uid) : null }
    readonly property var sp: GadgetStore.sanitize(spec || (inst && inst.spec) || GadgetStore.blankSpec(),
                                                   (spec || (inst && inst.spec) || {}).trusted === true)
    readonly property bool live: !preview && sp.trusted
    readonly property bool blocked: !preview && !sp.trusted && GadgetStore.commandsOf(sp).length > 0
    signal ran()               // a button ran: refresh everything

    // ── geometry ────────────────────────────────────────────────────────
    readonly property real cell: sp.body.size === "l" ? 1.9 : 1.6
    readonly property int bodyW: ({ s: 230, m: 290, l: 360 })[sp.body.size]
    function rowsOf(l) { return l.kind === "graph" ? 26 : l.px === 2 ? 17 : 10 }
    readonly property var rowStart: {
        const r = []; let at = 1
        for (const l of sp.lines) { r.push(at); at += rowsOf(l) }
        r.push(at)
        return r
    }
    readonly property int lcdRows: blocked ? 21 : Math.max(10, rowStart[rowStart.length - 1])
    readonly property real lcdH: lcdRows * cell + 2 * 6 + 2 * 5 + 2
    readonly property bool hasKeys: sp.buttons.length > 0 && !blocked
    readonly property real mx: ({ rounded: 16, tv: 18, dome: 24, pod: 34, pebble: 38, capsule: Math.min(48, height * 0.24) })[sp.body.kind]
    readonly property real topM: sp.body.kind === "dome" ? 30 : 18
    // round-ended bodies get extra width so the screen keeps its size
    readonly property real extraW: sp.body.kind === "pod" ? 30 : sp.body.kind === "pebble" ? 40
        : sp.body.kind === "capsule" ? Math.max(0, 2 * mx - 32) : 0
    width: bodyW + extraW
    height: topM + lcdH + (hasKeys ? 56 : 12) + 22

    AeroBody {
        anchors.fill: parent
        kind: g.sp.body.kind
        radius: Theme.r(26)
        color: g.sp.body.color
        specularHeight: 0.4

        AeroLcd {
            id: lcd
            x: g.mx; y: g.topM
            width: parent.width - 2 * g.mx; height: g.lcdH
            bezel: 5; radius: Theme.r(12); cell: g.cell; pad: 6
            cushion: g.sp.body.kind === "pebble" ? 0.5 : 0

            // waiting for the commands to be allowed
            LcdText { visible: g.blocked; col: 1; row: 1; text: "NEEDS YOUR OK" }
            LcdMarquee { visible: g.blocked; col: 1; row: 11; cols: lcd.cols - 2; level: 0.7; text: "RIGHT-CLICK › EDIT TO REVIEW ITS COMMANDS" }

            Repeater {
                model: g.blocked ? [] : g.sp.lines
                delegate: Item {
                    id: line
                    required property var modelData
                    required property int index
                    readonly property var l: modelData
                    property real cell: lcd.cell
                    y: g.rowStart[index] * cell
                    width: lcd.innerWidth; height: g.rowsOf(l) * cell

                    property string out: ""
                    property var hist: []
                    readonly property bool runs: g.live && l.kind !== "text" && l.command !== ""
                    readonly property real num: { const m = String(out).match(/-?\d+(\.\d+)?/); return m ? Number(m[0]) : 0 }
                    // what the Studio preview shows instead of running anything
                    readonly property string sampleOut: l.kind === "command" ? (l.command ? "--" : "") : ""
                    readonly property real sampleNum: 62
                    readonly property var sampleHist: [30, 42, 38, 55, 61, 48, 70, 66, 52, 58, 74, 63, 45, 50, 68, 72, 60, 55, 64, 80]

                    Process {
                        id: proc
                        command: ["sh", "-c", line.l.command]
                        stdout: StdioCollector {
                            onStreamFinished: {
                                const t = text.trim().split("\n")[0] || ""
                                line.out = t
                                if (line.l.kind === "graph") line.hist = line.hist.concat([line.num]).slice(-60)
                            }
                        }
                    }
                    Timer {
                        interval: line.l.interval * 1000
                        running: line.runs && g.visible
                        repeat: true; triggeredOnStart: true
                        onTriggered: if (!proc.running) proc.running = true
                    }
                    Connections { target: g; function onRan() { if (line.runs) refresh.restart() } }
                    Timer { id: refresh; interval: 400; onTriggered: if (!proc.running) proc.running = true }

                    readonly property string label: l.text
                    readonly property string shown: l.kind === "text" ? label
                        : (label ? label + " " : "") + (g.live ? out : sampleOut)

                    LcdMarquee {
                        visible: line.l.kind === "text" || line.l.kind === "command"
                        col: 0; row: 0; px: line.l.px; cols: lcd.cols
                        text: line.shown
                    }
                    // meter: label, segmented bar, value
                    LcdText { id: mLabel; visible: line.l.kind === "meter"; col: 0; row: 0; text: line.label }
                    LcdMeter {
                        visible: line.l.kind === "meter"
                        readonly property int start: line.label ? mLabel.dotsWide + 2 : 0
                        col: start; row: 1
                        segW: 2; gapW: 1
                        segments: Math.max(4, Math.floor((lcd.cols - start - 20) / 3))
                        value: Math.max(0, Math.min(1, (g.live ? line.num : line.sampleNum) / 100))
                    }
                    LcdText {
                        visible: line.l.kind === "meter"
                        col: lcd.cols - dotsWide; row: 0
                        text: Math.round(g.live ? line.num : line.sampleNum) + "%"
                    }
                    // graph: label + latest value, then the trace
                    LcdText { visible: line.l.kind === "graph"; col: 0; row: 0; text: line.label }
                    LcdText {
                        visible: line.l.kind === "graph"
                        col: lcd.cols - dotsWide; row: 0; level: 0.8
                        text: g.live ? line.out : "62"
                    }
                    LcdBars {
                        visible: line.l.kind === "graph"
                        col: 0; row: 9; cols: lcd.cols; rows: 15
                        values: {
                            const h = g.live ? line.hist : line.sampleHist
                            const hi = Math.max(1, ...h)
                            return h.slice(-Math.floor(lcd.cols / 2)).map(v => Math.max(0, v) / hi)
                        }
                    }
                }
            }
        }

        // keys
        Row {
            visible: g.hasKeys
            anchors.horizontalCenter: parent.horizontalCenter
            y: g.topM + g.lcdH + 9
            spacing: 14
            Repeater {
                model: g.hasKeys ? g.sp.buttons : []
                delegate: AeroButton {
                    required property var modelData
                    width: 36; height: 36
                    glyph: modelData.glyph; glyphSize: 15
                    sound: "toggle"
                    onClicked: {
                        if (!g.live || !modelData.command) return
                        Quickshell.execDetached(["sh", "-c", modelData.command])
                        g.ran()
                    }
                    // the key's label, shown on hover
                    Rectangle {
                        visible: parent.hovered && modelData.label !== ""
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -height - 6
                        width: tip.implicitWidth + 16; height: 22; radius: Theme.r(11)
                        color: Qt.rgba(0.03, 0.2, 0.45, 0.85)
                        Text { id: tip; anchors.centerIn: parent; text: modelData.label; color: "white"; font.family: Theme.fontUi; font.pixelSize: 11 }
                    }
                }
            }
        }

        // status LED
        AeroLed {
            id: led
            x: g.mx + 4; y: parent.height - 17
            color: g.sp.led.color
            on: g.sp.led.command === "" ? g.live : ledProc.lit
        }
        // the gadget's name, embossed
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 21
            width: parent.width - 2 * g.mx - 40
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: g.sp.name.toUpperCase()
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 9; font.letterSpacing: 3
            color: Theme.alpha(Theme.text, 0.5)
            style: Text.Raised; styleColor: Qt.rgba(0, 0.1, 0.3, 0.35)
        }
    }

    Process {
        id: ledProc
        property bool lit: false
        command: ["sh", "-c", g.sp.led.command]
        stdout: StdioCollector { onStreamFinished: if (g.sp.led.match) ledProc.lit = text.indexOf(g.sp.led.match) >= 0 }
        onExited: code => { if (!g.sp.led.match) lit = code === 0 }
    }
    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true
        running: g.live && g.sp.led.command !== "" && g.visible
        onTriggered: if (!ledProc.running) ledProc.running = true
    }
    onRan: ledKick.restart()
    Timer { id: ledKick; interval: 500; onTriggered: if (g.live && g.sp.led.command && !ledProc.running) ledProc.running = true }
}
