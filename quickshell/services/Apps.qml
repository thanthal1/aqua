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
        const keyring = electron.includes(entry.id)
        const oneKitty = entry.id === "kitty" && cmd.length > 0 && !cmd.includes("-1") && !cmd.includes("--single-instance")
        if (oneKitty) cmd.splice(1, 0, ...kittyShared)
        if (keyring) cmd.splice(cmd.includes("--") ? cmd.indexOf("--") : cmd.length, 0, "--password-store=gnome-libsecret")
        if ((look || keyring || oneKitty) && cmd.length && !entry.runInTerminal) {
            const env = {}
            if (look) env.GTK_THEME = look.theme
            if (look && look.light) env.ADW_DEBUG_COLOR_SCHEME = "prefer-light"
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

    // ── the terminal, ready ─────────────────────────────────────────────
    // kitty takes most of a second to start, but a running one opens another
    // window in a fifth of that. So one waits, with no window, from shortly
    // after login (settings.terminalReady; about 80 MB). It's started apart
    // from the shell: restarting AQUA must not close your terminals.
    readonly property var kittyShared: ["-1", "--instance-group", "aqua"]
    Timer {
        interval: 8000; running: Config.data.terminalReady !== false
        onTriggered: Quickshell.execDetached({ workingDirectory: Quickshell.env("HOME"), command: ["sh", "-c",
            'command -v kitty >/dev/null || exit 0; pgrep -u "$(id -u)" -f "^([^ ]*/)?kitty -1 --instance-group aqua --start-as=hidden" >/dev/null && exit 0; '
            + 'exec kitty -1 --instance-group aqua --start-as=hidden >/dev/null 2>&1'] })
    }

    // Electron apps don't know niri, so without being told they save logins
    // nowhere (scripts/aqua-electron.py). Looked up again when apps change.
    property var electron: []
    readonly property int appCount: all.length
    onAppCountChanged: electronSoon.restart()
    Timer { id: electronSoon; interval: 2000; running: true; onTriggered: electronProc.running = true }
    Process {
        id: electronProc
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/aqua-electron.py"]
        stdout: StdioCollector { onStreamFinished: { try { a.electron = JSON.parse(text) } catch (e) {} } }
    }

    // ── warming ─────────────────────────────────────────────────────────
    // When you're about to open an app (hovering it in the dock, or it's the
    // highlighted launcher result), start it in the background so the window
    // comes up sooner. Only apps that can run with no window qualify: the
    // D-Bus-activatable ones (most GNOME/GTK apps, Files among them). Their
    // service file says how; we run that command ourselves rather than poke
    // D-Bus, so it gets the same Aqua look environment a real launch would —
    // the click then opens its window in this already-styled process.
    // Others (Firefox, kitty) can't start windowless, so they're left alone.
    property var services: ({})     // app id → its D-Bus service Exec
    property var warmedAt: ({})
    function warm(entry) {
        if (!entry || !entry.id) return
        const exec = services[entry.id]
        if (!exec) return
        const now = Date.now()
        if (now - (warmedAt[entry.id] || 0) < 8000) return
        warmedAt[entry.id] = now
        const look = WindowRules.lookForEntry(entry)
        const env = {}
        if (look) { env.GTK_THEME = look.theme; if (look.light) env.ADW_DEBUG_COLOR_SCHEME = "prefer-light" }
        Quickshell.execDetached({ command: ["sh", "-c", exec], environment: env,
                                  workingDirectory: Quickshell.env("HOME") })
    }
    Process {
        running: true
        // user services first, so an override (like AQUA's mako stub) wins
        command: ["sh", "-c", 'for d in "${XDG_DATA_HOME:-$HOME/.local/share}/dbus-1/services" /usr/share/dbus-1/services; do'
            + ' for f in "$d"/*.service; do [ -f "$f" ] || continue;'
            + ' n=$(sed -n "s/^Name=//p" "$f" | head -1); e=$(sed -n "s/^Exec=//p" "$f" | head -1);'
            + ' [ -n "$n" ] && [ -n "$e" ] && printf "%s\t%s\n" "$n" "$e"; done; done']
        stdout: StdioCollector { onStreamFinished: {
            const m = {}
            for (const line of text.split("\n")) {
                const i = line.indexOf("\t")
                if (i < 1) continue
                const name = line.slice(0, i), exec = line.slice(i + 1)
                if (!(name in m) && !exec.includes("/bin/false")) m[name] = exec
            }
            a.services = m
        } }
    }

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
