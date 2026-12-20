pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "ShortcutActions.js" as A

// Every keyboard shortcut, AQUA's and niri's: ~/.config/niri/shortcuts.kdl,
// read and written by scripts/aqua-shortcuts.py (which moves config.kdl's own
// binds in the first time, and checks every save with `niri validate`).
// Settings › Shortcuts shows and edits them; editing the file by hand works
// too, and the page follows.
Singleton {
    id: sc
    readonly property string script: Quickshell.shellDir + "/scripts/aqua-shortcuts.py"
    property var groups: []          // [{name, binds: [{keys, title, props, action, disabled, note}]}]
    property var elsewhere: []       // binds outside shortcuts.kdl (read-only here)
    property string file: ""
    property bool hasDefaults: false
    property bool loading: false
    property bool saving: false
    property string error: ""        // the last thing that went wrong
    property string notice: ""       // the last thing that went right
    property int revision: 0
    property bool wanted: false      // load only once something asks

    function load() { wanted = true; if (!lister.running) { loading = true; lister.running = true } }

    // words for a shortcut
    function appName(id) { const e = Apps.byId(id); return e && e.name ? e.name : id }
    function describe(action) { return A.describe(action, appName) }
    function name(b) { return b.title || describe(b.action) }
    function keyParts(keys) { return A.keyParts(keys) }

    // which shortcut already uses these keys: {g, i, bind} or null
    function owner(keys, skipG, skipI) {
        const n = A.norm(keys)
        for (let g = 0; g < groups.length; g++)
            for (let i = 0; i < groups[g].binds.length; i++) {
                if (g === skipG && i === skipI) continue
                const b = groups[g].binds[i]
                if (!b.disabled && A.norm(b.keys) === n) return { g: g, i: i, bind: b }
            }
        for (const b of elsewhere) if (A.norm(b.keys) === n) return { g: -1, i: -1, bind: b }
        return null
    }

    function copy() { return JSON.parse(JSON.stringify(groups)) }
    // put a shortcut in place (gi/ii = where it was, -1 for a new one)
    function put(bind, groupName, gi, ii, replaceOwner) {
        const gs = copy()
        if (replaceOwner) {
            const o = owner(bind.keys, gi, ii)
            if (o && o.g >= 0) {
                gs[o.g].binds.splice(o.i, 1)
                if (o.g === gi && o.i < ii) ii--
            }
        }
        if (gi >= 0 && ii >= 0) {
            const same = gs[gi] && gs[gi].name === groupName
            if (same) { gs[gi].binds[ii] = bind; return save(gs, "Saved " + bind.keys) }
            gs[gi].binds.splice(ii, 1)
        }
        let g = gs.find(x => x.name === groupName)
        if (!g) { g = { name: groupName, binds: [] }; gs.push(g) }
        g.binds.push(bind)
        return save(gs.filter(x => x.binds.length || x.name === groupName), "Saved " + bind.keys)
    }
    function remove(gi, ii) {
        const gs = copy(); const k = gs[gi].binds[ii].keys
        gs[gi].binds.splice(ii, 1)
        save(gs.filter(x => x.binds.length), "Removed " + k)
    }
    function setDisabled(gi, ii, off) {
        const gs = copy(); gs[gi].binds[ii].disabled = off
        save(gs, (off ? "Switched off " : "Switched on ") + gs[gi].binds[ii].keys)
    }

    property string pendingNotice: ""
    function save(gs, notice) {
        if (saver.running) { error = "Still saving the last change"; return false }
        error = ""; pendingNotice = notice || "Saved"; saving = true
        saver.command = ["python3", script, "save", JSON.stringify({ groups: gs })]
        saver.running = true
        return true
    }
    function reset() {
        if (saver.running) return
        error = ""; pendingNotice = "Back to AQUA's shortcuts (the old file is kept beside it)"; saving = true
        saver.command = ["python3", script, "reset"]
        saver.running = true
    }
    function openFile() { if (file) Quickshell.execDetached(["xdg-open", file]) }

    Process {
        id: lister
        command: ["python3", sc.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                sc.loading = false
                try {
                    const d = JSON.parse(text)
                    sc.groups = d.groups || []
                    sc.elsewhere = d.elsewhere || []
                    sc.file = d.file || ""
                    sc.hasDefaults = !!d.defaults
                    if (d.error) sc.error = d.error
                    sc.revision++
                } catch (e) {
                    sc.error = "Couldn't read the shortcuts: " + e
                }
            }
        }
    }
    Process {
        id: saver
        stdout: StdioCollector {
            onStreamFinished: {
                sc.saving = false
                let r = null
                try { r = JSON.parse(text) } catch (e) { sc.error = "Saving failed: " + text.slice(0, 300); return }
                if (r.ok) { sc.notice = sc.pendingNotice; sc.error = ""; Sound.play("toggle", 0.6) }
                else { sc.error = r.error || "niri didn't accept that"; Sound.play("error") }
                sc.load()
            }
        }
    }

    // hand edits to the file show up straight away
    FileView {
        path: sc.wanted && sc.file ? sc.file : ""
        watchChanges: true
        printErrors: false
        onFileChanged: if (!saver.running) sc.load()
    }
}
