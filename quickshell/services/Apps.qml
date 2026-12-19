pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Application catalogue + launch history (persisted) for ranking.
Singleton {
    id: a
    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && e.name)
        .sort((x, y) => x.name.localeCompare(y.name))
    property alias counts: store.counts

    function byId(id) {
        return DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id) || null
    }
    readonly property var pinned: all.length >= 0 ? (Config.data.pinned || []).map(id => a.byId(id)).filter(e => e) : []
    readonly property var frequent: all.slice().filter(e => (counts[e.id] || 0) > 0)
        .sort((x, y) => (counts[y.id] || 0) - (counts[x.id] || 0)).slice(0, 6)

    function launch(entry) {
        if (!entry) return
        // the Aqua look recolours GTK 4 apps from the inside: a per-app
        // theme (scripts/aqua-look.py), and from Restyle up libadwaita's
        // light scheme
        const look = WindowRules.lookForEntry(entry)
        const cmd = entry.command ? Array.from(entry.command) : []
        if (look && cmd.length && !entry.runInTerminal) {
            const env = { GTK_THEME: look.theme }
            if (look.light) env.ADW_DEBUG_COLOR_SCHEME = "prefer-light"
            Quickshell.execDetached({ command: cmd, environment: env,
                                      workingDirectory: entry.workingDirectory || Quickshell.env("HOME") })
        } else
            entry.execute()
        const c = Object.assign({}, store.counts)
        c[entry.id] = (c[entry.id] || 0) + 1
        store.counts = c
        Stats.launches += 1
        Sound.play("launch")
        a.launched(entry.id)
    }
    signal launched(string id)

    function score(e, q) {
        q = q.toLowerCase()
        const n = e.name.toLowerCase()
        const g = (e.genericName || "").toLowerCase()
        const kw = (e.keywords || []).join(" ").toLowerCase()
        let s = 0
        if (n === q) s = 1000
        else if (n.startsWith(q)) s = 700
        else if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q))) s = 500
        else if (n.includes(q)) s = 400
        else if (g.includes(q)) s = 250
        else if (kw.includes(q) || (e.comment || "").toLowerCase().includes(q) || (e.id || "").toLowerCase().includes(q)) s = 150
        else {
            // initials / subsequence fuzzy
            let i = 0
            for (const ch of n) if (ch === q[i]) i++
            if (i === q.length) s = 80
        }
        return s ? s + Math.min(100, (counts[e.id] || 0) * 5) : 0
    }
    function search(q) {
        return all.map(e => ({ e: e, s: score(e, q) })).filter(x => x.s > 0)
            .sort((x, y) => y.s - x.s).slice(0, 24).map(x => x.e)
    }

    FileView {
        path: Config.stateDir + "/launches.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter { id: store; property var counts: ({}) }
    }
}
