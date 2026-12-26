pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The audio spectrum every visualiser draws: AudioBars.bars(n) gives n
// levels, 0–1, low notes first. Only runs while something showing it is
// visible (use() / unuse()), and music is playing.
//
// Two sources, same output:
//   - the noctalia-qs fork's PwAudioSpectrum, when the runtime has it;
//   - otherwise cava in raw mode (upstream Quickshell has no spectrum).
// Both listen to what the speakers play (the default output's monitor),
// never a microphone. AQUA_SPECTRUM=cava forces cava, to test it.
Singleton {
    id: ab
    readonly property int count: 32
    property var values: []
    property var users: ({})
    // Listening costs a little even in silence, so only while something plays.
    readonly property bool active: Object.keys(users).length > 0 && Theme.animate && Media.playing

    function use(who) { if (!(who in users)) { const u = Object.assign({}, users); u[who] = 1; users = u } }
    function unuse(who) { if (who in users) { const u = Object.assign({}, users); delete u[who]; users = u } }
    // n levels from the 32: each is the loudest of its slice
    function bars(n) {
        const v = values, out = []
        if (!v.length) { for (let i = 0; i < n; i++) out.push(0); return out }
        for (let i = 0; i < n; i++) {
            const a = Math.floor(i * v.length / n), b = Math.max(a + 1, Math.floor((i + 1) * v.length / n))
            let m = 0
            for (let k = a; k < b; k++) m = Math.max(m, v[k])
            out.push(Math.min(1, m))
        }
        return out
    }
    onActiveChanged: if (!active) { values = []; next = null }

    // the fork's spectrum, made at runtime so this file loads without it
    property QtObject pw: null
    readonly property string source: pw ? "pipewire" : "cava"
    Component.onCompleted: {
        if (Quickshell.env("AQUA_SPECTRUM") === "cava") return
        try {
            pw = Qt.createQmlObject('import Quickshell.Services.Pipewire; PwAudioSpectrum { barCount: 32; smoothing: true }', ab, "AudioBarsPw")
        } catch (e) { pw = null }
    }
    Binding { target: ab.pw; when: ab.pw !== null; property: "node"; value: Audio.sink }
    Binding { target: ab.pw; when: ab.pw !== null; property: "enabled"; value: ab.active }
    Binding { target: ab.pw; when: ab.pw !== null; property: "frameRate"; value: 30 }
    Connections {
        target: ab.pw
        ignoreUnknownSignals: true
        function onValuesChanged() { if (ab.active) ab.next = ab.pw.values || [] }
    }
    // shown on the shared beat, with everything else that moves
    property var next: null
    OnBeat {
        on: ab.active; every: Theme.perf === "max" ? 1 : 2
        onStepped: { if (ab.next) { ab.values = ab.next; ab.next = null } }
    }

    // cava: one line per frame, "12;340;…;" out of 1000
    Process {
        id: cava
        running: ab.active && !ab.pw
        command: ["cava", "-p", Quickshell.shellDir + "/services/cava-raw.conf"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";"), v = []
                for (const p of parts) if (p !== "") v.push(Number(p) / 1000)
                if (v.length) ab.next = v
            }
        }
    }
}
