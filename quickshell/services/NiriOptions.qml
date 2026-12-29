pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// niri's own options for Settings › Windows and Mouse & keyboard: how the
// mouse, touchpad and keyboard behave, and how windows are framed, laid out
// and moved. What you choose is kept in settings.niri, and
// scripts/aqua-niri.py writes it to ~/.config/niri/aqua-options.kdl, after
// checking it with `niri validate`. An option you haven't touched isn't
// written: it stays (and shows) as your niri config has it.
Singleton {
    id: n
    property var now: ({})          // option → what your niri config says without AQUA
    property var locked: ({})       // option → the file that sets it after AQUA, so it wins
    property bool included: true    // does your niri config include aqua.kdl?
    property bool ready: false
    property string error: ""

    // settings.niri, but up to date at once: read back right after a change,
    // Config still has the one before, and a second choice would undo the first
    property var chosen: Config.data.niri || {}
    function keep(c) { chosen = c; settle.restart(); Config.set("niri", c) }
    Timer { id: settle; interval: 600; onTriggered: n.follow() }
    function follow() { const c = Config.data.niri || {}; if (JSON.stringify(c) !== JSON.stringify(chosen)) chosen = c }
    Connections { target: Config.data; function onNiriChanged() { if (!settle.running) n.follow() } }
    function get(key) { return chosen[key] !== undefined && !locked[key] ? chosen[key] : now[key] }
    function set(key, v) { const c = Object.assign({}, chosen); c[key] = v; keep(c) }
    // back to what your niri config says
    function reset(keys) { const c = Object.assign({}, chosen); for (const k of keys) delete c[k]; keep(c) }
    function changed(keys) { return keys.some(k => chosen[k] !== undefined) }

    // the accent only matters to a frame in the accent colour
    readonly property string wants: JSON.stringify(chosen.frameColour === "accent"
        ? Object.assign({}, chosen, { accent: "" + Config.data.accent, accent2: "" + Config.data.accentSecondary }) : chosen)
    onWantsChanged: writer.restart()
    Component.onCompleted: writer.restart()
    // your own config changed: a section AQUA writes whole starts from yours
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri/config.kdl"
        watchChanges: true; printErrors: false
        onFileChanged: { reload(); writer.restart() }
    }
    Timer { id: writer; interval: 350; onTriggered: { if (proc.running) writer.restart(); else proc.running = true } }
    Process {
        id: proc
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/aqua-niri.py", "apply", n.wants]
        stdout: StdioCollector { onStreamFinished: {
            let r
            try { r = JSON.parse(text) } catch (e) { return }
            if (r.now) { n.now = r.now; n.locked = r.locked; n.included = r.included; n.ready = true }
            const was = n.error
            n.error = r.ok ? "" : r.error || "niri didn't accept the change"
            if (n.error) console.warn("NiriOptions:", n.error)
            if (n.error && !was) Quickshell.execDetached(["notify-send", "-a", "AQUA", "-u", "critical", "Window and input settings not applied",
                                                          "niri rejected them, so the previous ones stay."])
        } }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("aqua-niri:", text.trim()) }
    }

    // ── keyboard layouts ─────────────────────────────────────────────────
    property var allLayouts: []     // [{ l, v, name }], loaded when Settings shows them
    function loadLayouts() { if (!allLayouts.length) lister.running = true }
    function layoutName(e) { const f = allLayouts.find(x => x.l === e.l && x.v === (e.v || "")); return f ? f.name : e.l + (e.v ? " (" + e.v + ")" : "") }
    function findLayouts(q) {
        const words = q.trim().toLowerCase().split(/\s+/).filter(w => w)
        if (!words.length) return []
        const starts = x => x.name.toLowerCase().startsWith(words[0]) || x.l === words[0]
        const hit = allLayouts.filter(x => words.every(w => (x.name + " " + x.l + " " + x.v).toLowerCase().includes(w)))
        return hit.filter(starts).concat(hit.filter(x => !starts(x))).slice(0, 8)
    }
    Process {
        id: lister
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/aqua-niri.py", "layouts"]
        stdout: StdioCollector { onStreamFinished: { try { n.allLayouts = JSON.parse(text) } catch (e) {} } }
    }
}
