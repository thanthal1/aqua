pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Screen recording. scripts/aqua-record.sh does the recording (video from
// wf-recorder, sound from PipeWire) and this follows it: the picker overlay
// chooses what to record, the bar shows a red light and the time, and a
// "Recording saved" bubble offers Open / Show in Files at the end.
//
// state: idle → picking (the overlay) → countdown → starting → recording
//        → saving → idle
Singleton {
    id: r
    readonly property string script: Quickshell.shellDir + "/scripts/aqua-record.sh"
    property string state: "idle"
    readonly property bool active: state === "recording" || state === "saving"
    property int count: 0            // countdown number on screen
    property int elapsed: 0          // seconds recorded
    property real startedAt: 0
    property string file: ""
    property var target: null        // {output: name} or {region: "X,Y WxH"}
    readonly property string folder: Config.data.recordFolder
        || ((Quickshell.env("XDG_VIDEOS_DIR") || (Quickshell.env("HOME") + "/Videos")) + "/Recordings")

    // nerd-font glyphs (written as code points so no editor eats them)
    readonly property string gRecord: String.fromCodePoint(0xF044B)
    readonly property string gVideo: String.fromCodePoint(0xF0567)
    readonly property string gCamera: String.fromCodePoint(0xF0100)

    function fmt(s) { const m = Math.floor(s / 60), x = s % 60; return m + ":" + (x < 10 ? "0" : "") + x }

    // open the picker, or stop if a recording is running
    function toggle() {
        if (state === "recording") stop()
        else if (state === "idle") pick()
        else if (state === "picking" || state === "countdown") cancel()
    }
    function pick() { if (state === "idle") state = "picking" }
    function cancel() {
        if (state !== "picking" && state !== "countdown") return
        tick.stop(); target = null; state = "idle"
    }
    // from the picker (or IPC): what to record
    function begin(what) {
        if (state !== "idle" && state !== "picking") return
        target = what
        if (Config.data.recordCountdown !== false) {
            count = 3; state = "countdown"; Sound.play("bubble", 0.6); tick.restart()
        } else {
            state = "starting"; launchSoon.restart()
        }
    }
    function stop() { if (state === "recording") Quickshell.execDetached([script, "stop"]) }

    // niri's own screenshot UI, after the Control Center has slid away
    function screenshot() { shotSoon.restart() }
    Timer { id: shotSoon; interval: 380; onTriggered: Quickshell.execDetached(["niri", "msg", "action", "screenshot"]) }

    Timer {
        id: tick
        interval: 900; repeat: true
        onTriggered: {
            r.count--
            if (r.count > 0) { Sound.play("bubble", 0.6); return }
            tick.stop(); r.state = "starting"; launchSoon.restart()
        }
    }
    // the overlay has to be off the screen before the first frame is taken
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
