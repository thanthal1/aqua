pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Screenshots and screen recording, behind one capture bar.
//
// The capture bar (recorder/CapturePicker.qml, one per screen) has two
// sides: Screenshot and Record. You aim at an area (drag), a screen or (for
// screenshots) a window, and press the button.
// - Screenshot: the screen is frozen while you choose (a still from grim),
//   so menus and tooltips stay put; scripts/aqua-shot.sh cuts the shot from
//   the still, saves it, copies it, and a bubble offers Open / Show in Files.
// - Record: scripts/aqua-record.sh records (video from wf-recorder, sound
//   from PipeWire) after a 3-2-1 count-in; the bar shows a red light and
//   the time, and "Recording saved" offers Open / Show in Files.
//
// ui (the capture bar): none → freezing → picking → snapping/shooting → flash → none
//                       picking → countdown → none (and the recording starts)
// state (the recording): idle → starting → recording → saving → idle
// A screenshot can be taken while a recording runs.
Singleton {
    id: r
    readonly property string script: Quickshell.shellDir + "/scripts/aqua-record.sh"
    readonly property string shotScript: Quickshell.shellDir + "/scripts/aqua-shot.sh"

    property string ui: "none"
    property string mode: "shot"         // shot | record
    property string aim: "area"          // area | screen | window
    readonly property bool barShown: !quiet && (ui === "picking" || ui === "countdown" || ui === "snapping" || ui === "flash")
    property bool quiet: false           // a shot straight from a key: no bar, no dimming
    property var frozen: ({})            // screen name → still (file path)
    readonly property bool isFrozen: mode === "shot" && Object.keys(frozen).length > 0
    property var shotFrom: null          // {screen, x, y, w, h}: where the last shot was, for the flash
    property string lastShot: ""

    property string state: "idle"
    readonly property bool active: state === "recording" || state === "saving"
    property int count: 0                // countdown number on screen
    property int elapsed: 0              // seconds recorded
    property real startedAt: 0
    property string file: ""
    property var target: null            // {output: name} or {region: "X,Y WxH"}
    readonly property string folder: Config.data.recordFolder
        || ((Quickshell.env("XDG_VIDEOS_DIR") || (Quickshell.env("HOME") + "/Videos")) + "/Recordings")
    readonly property string shotFolder: Config.data.shotFolder
        || ((Quickshell.env("XDG_PICTURES_DIR") || (Quickshell.env("HOME") + "/Pictures")) + "/Screenshots")

    // nerd-font glyphs (written as code points so no editor eats them)
    readonly property string gRecord: String.fromCodePoint(0xF044B)
    readonly property string gVideo: String.fromCodePoint(0xF0567)
    readonly property string gCamera: String.fromCodePoint(0xF0100)

    function fmt(s) { const m = Math.floor(s / 60), x = s % 60; return m + ":" + (x < 10 ? "0" : "") + x }

    // ---- opening and closing the capture bar ----
    // delay: let something slide out of the way first (the Control Center)
    function pick(m, delay) {
        if (ui !== "none") return
        m = m || "shot"
        if (m === "record" && state !== "idle") return
        mode = m
        aim = m === "shot" ? "area" : "screen"
        if (m === "shot") freeze(delay || 0)
        else if (delay) { ui = "freezing"; openSoon.interval = delay; openSoon.restart() }
        else ui = "picking"
    }
    Timer { id: openSoon; onTriggered: r.ui = "picking" }

    function setMode(m) {
        if (ui !== "picking" || m === mode) return
        if (m === "record" && state !== "idle") return
        mode = m
        if (m === "shot") { aim = "area"; freeze(0) }
        else { if (aim === "window") aim = "screen"; unfreeze() }
    }
    function cancel() {
        if (ui === "none") return
        tick.stop(); openSoon.stop(); freezeSoon.stop()
        if (ui === "countdown") target = null
        ui = "none"; unfreeze()
    }
    // the Screenshot key: open it, or close it again
    function capture() { if (ui === "none") pick("shot"); else if (ui === "picking") cancel() }
    // the Record key: stop a recording, or open / close the bar
    function toggle() {
        if (state === "recording") stop()
        else if (ui === "picking" || ui === "countdown") cancel()
        else if (ui === "none" && state === "idle") pick("record")
    }
    // a screenshot straight away, without the bar: {screen: name} or {window: id}
    function shootNow(what) {
        if (ui !== "none") return
        quiet = true; mode = "shot"; frozen = ({}); ui = "picking"
        shoot(what)
    }
    onUiChanged: if (ui === "none") quiet = false
    // the bar's button (Enter), pressed from outside: the bar on that screen takes it
    signal goRequested(string screenName)
    // old name, kept for anything that still calls it
    function screenshot() { pick("shot", 380) }

    // ---- the still ----
    // the bar has to be off the screen before grim looks (if it was up)
    function freeze(delay) {
        ui = "freezing"; frozen = ({}); freezeCollected = ({})
        freezeSoon.interval = Math.max(delay, 120)
        freezeSoon.restart()
    }
    function unfreeze() {
        if (Object.keys(frozen).length) Quickshell.execDetached([shotScript, "unfreeze"])
        frozen = ({})
    }
    property var freezeCollected: ({})
    Timer { id: freezeSoon; onTriggered: freezer.running = true }
    Process {
        id: freezer
        command: [r.shotScript, "freeze"]
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/^frozen (\S+) (.+)$/)
                if (m) { const f = r.freezeCollected; f[m[1]] = m[2]; r.freezeCollected = f }
            }
        }
        // no still is fine too: the shot is then taken live
        onExited: { r.frozen = r.freezeCollected; if (r.ui === "freezing") r.ui = "picking" }
    }

    // ---- screenshots ----
    // what: {area: {screen, x, y, w, h}} | {screen: name, w, h} | {window: id}
    function shoot(what) {
        if (ui !== "picking" || mode !== "shot") return
        const args = [shotScript, "--dir", shotFolder]
        if (what.area) {
            const a = what.area
            args.push("area", a.screen, String(Math.round(a.x)), String(Math.round(a.y)), String(Math.round(a.w)), String(Math.round(a.h)))
            shotFrom = a
        } else if (what.screen) {
            args.push("screen", what.screen); shotFrom = { screen: what.screen, x: 0, y: 0, w: what.w || 0, h: what.h || 0 }
        } else if (what.window !== undefined) {
            args.push("window", String(what.window)); shotFrom = null
        } else return
        shooter.command = args
        // from a still or of one window: the bar can stay up (and flash);
        // live: it has to get out of the picture first
        // the shutter sounds as you press when the picture is already there (a still)
        clicked = isFrozen && what.window === undefined
        if (clicked) Sound.play("shutter", 0.8)
        if (isFrozen || what.window !== undefined) { ui = "snapping"; shooter.running = true }
        else { ui = "shooting"; shootSoon.restart() }
    }
    property bool clicked: false
    Timer { id: shootSoon; interval: 260; onTriggered: shooter.running = true }
    Process {
        id: shooter
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("saved ")) {
                    r.lastShot = line.slice(6)
                    if (!r.clicked) Sound.play("shutter", 0.8)
                    r.ui = "flash"; flashDone.restart()
                } else if (line.startsWith("error ")) {
                    Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-u", "critical", "Couldn't take the screenshot", line.slice(6)])
                    Sound.play("error")
                    r.ui = "none"; r.unfreeze()
                }
            }
        }
        onExited: if (r.ui === "snapping" || r.ui === "shooting") { r.ui = "none"; r.unfreeze() }
    }
    Timer { id: flashDone; interval: 900; onTriggered: { if (r.ui === "flash") r.ui = "none"; r.unfreeze() } }

    // ---- recording ----
    // from the bar (or IPC): what to record
    function begin(what) {
        if (state !== "idle" || (ui !== "none" && ui !== "picking")) return
        mode = "record"
        target = what
        if (Config.data.recordCountdown !== false) {
            count = 3; ui = "countdown"; Sound.play("bubble", 0.6); tick.restart()
        } else {
            ui = "none"; state = "starting"; launchSoon.restart()
        }
    }
    function stop() { if (state === "recording") Quickshell.execDetached([script, "stop"]) }

    Timer {
        id: tick
        interval: 900; repeat: true
        onTriggered: {
            r.count--
            if (r.count > 0) { Sound.play("bubble", 0.6); return }
            tick.stop(); r.ui = "none"; r.state = "starting"; launchSoon.restart()
        }
    }
    // the bar has to be off the screen before the first frame is taken
    Timer { id: launchSoon; interval: 260; onTriggered: r.launch() }

    function launch() {
        const args = [script, "start", "--audio", Config.data.recordAudio || "system", "--dir", folder]
        if (target && target.region) args.push("--region", target.region)
        else if (target && target.output) args.push("--output", target.output)
        proc.command = args
        proc.running = true
    }

    Process {
        id: proc
        stdout: SplitParser { onRead: line => r.onLine(line) }
        onExited: {
            if (r.state === "starting" || r.state === "recording") {
                // ended without saving and without saying why
                Quickshell.execDetached(["notify-send", "-a", "Screen Recorder", "-u", "critical", "Recording stopped", "The recorder quit unexpectedly."])
                Sound.play("error")
            }
            r.state = "idle"; r.target = null
        }
    }

    function onLine(line) {
        const sp = line.indexOf(" ")
        const kind = sp < 0 ? line : line.slice(0, sp)
        const rest = sp < 0 ? "" : line.slice(sp + 1)
        if (kind === "recording") {
            file = rest; startedAt = Date.now(); elapsed = 0; state = "recording"
            Sound.play("launch", 0.7)
        } else if (kind === "saving") {
            state = "saving"
        } else if (kind === "saved") {
            const m = rest.match(/^(.*) (\d+)$/)
            const path = m ? m[1] : rest, secs = m ? parseInt(m[2]) : elapsed
            state = "idle"
            Sound.play("drop")
            Quickshell.execDetached([script, "notify", path, String(secs)])
        } else if (kind === "error") {
            state = "idle"
            Quickshell.execDetached(["notify-send", "-a", "Screen Recorder", "-u", "critical", "Couldn't record the screen", rest])
            Sound.play("error")
        }
    }

    Timer {
        running: r.state === "recording"
        interval: 250; repeat: true
        onTriggered: r.elapsed = Math.floor((Date.now() - r.startedAt) / 1000)
    }
}
