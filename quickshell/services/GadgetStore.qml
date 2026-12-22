pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The desktop's gadgets: which ones are on it, where, and (for custom
// gadgets) what they are. Saved in ~/.config/aqua/desktop-gadgets.json.
//
// Every gadget is an *instance* {uid, type, x, y, spec}: a built-in type
// ("weather", "music", …) or "custom", whose `spec` describes the device.
// Gadgets travel as JSON ("aqua-gadget" format); anything dropped in
// ~/.config/aqua/gadgets/ shows up in the Studio's library.
//
// Custom gadgets run shell commands. A gadget that came from a file or
// the clipboard is untrusted until its commands have been reviewed and
// approved in the Studio; "trusted" is never written into exports.
Singleton {
    id: st

    readonly property string file: Config.dir + "/desktop-gadgets.json"
    readonly property string libraryDir: Config.dir + "/gadgets"
    readonly property int formatVersion: 1
    property int rev: 0                 // bumps when any spec changes
    property bool ready: false
    readonly property ListModel model: ListModel {}   // {uid, type}: what the desktop layer instantiates
    property var library: []            // [{path, ok, error, data}]

    // built-in gadget types; `home` is the default spot (negative x = from the right edge)
    readonly property var catalogue: [
        { type: "music",       file: "MusicGadget.qml",      title: "AquaPod",         glyph: "󰝚", desc: "Music player for any MPRIS app",            home: [528, 660] },
        { type: "digitalClock",file: "DigitalClock.qml",     title: "Clock radio",     glyph: "󰥔", desc: "Big dot-matrix clock and date",            home: [642, 64] },
        { type: "analogClock", file: "AnalogClock.qml",      title: "Desk clock",      glyph: "󰅐", desc: "Analog clock on little feet",              home: [952, 64] },
        { type: "weather",     file: "WeatherGadget.qml",    title: "Weather station", glyph: "󰖐", desc: "Conditions and a 3-day forecast",          home: [-258, 64] },
        { type: "system",      file: "SystemGadget.qml",     title: "System monitor",  glyph: "󰍛", desc: "CPU, RAM, temperature, CPU trace",         home: [-266, 304] },
        { type: "network",     file: "NetworkGadget.qml",    title: "AquaLink",        glyph: "󰖩", desc: "Network name, rates and traffic graph",    home: [-266, 512] },
        { type: "speed",       file: "SpeedGadget.qml",      title: "Speed gauge",     glyph: "󰓅", desc: "Network throughput dial",                  home: [960, 410] },
        { type: "battery",     file: "BatteryGadget.qml",    title: "Battery cell",    glyph: "󰁹", desc: "Charge as glowing liquid",                 home: [1220, 270] },
        { type: "calendar",    file: "CalendarGadget.qml",   title: "Desk calendar",   glyph: "󰃭", desc: "Tear-off page in a stand",                 home: [1160, 64] },
        { type: "worldClock",  file: "WorldClockGadget.qml", title: "World time",      glyph: "󰥔", desc: "Cities from settings → worldClocks",       home: [952, 286] },
        { type: "visualizer",  file: "VisualizerGadget.qml", title: "AquaSound",       glyph: "󰓃", desc: "Speaker dock with a live equaliser",       home: [532, 500] },
        { type: "quote",       file: "QuoteGadget.qml",      title: "Daily pager",     glyph: "󰉾", desc: "One upbeat saying a day",                  home: [642, 210] },
        { type: "fishFacts",   file: "FishFacts.qml",        title: "Fish-o-Fax",      glyph: "󰈺", desc: "True fish facts on a pager",               home: [642, 350] },
        { type: "moon",        file: "MoonGadget.qml",       title: "Moon dial",       glyph: "󰽥", desc: "Tonight's phase",                          home: [12, 624] },
        { type: "globe",       file: "GlobeGadget.qml",      title: "Desk globe",      glyph: "󰇧", desc: "Earth lit by the real sun",                home: [316, 286] },
        { type: "aquarium",    file: "AquariumGadget.qml",   title: "Aquarium",        glyph: "󰈺", desc: "Persistent fish that need feeding",        home: [12, 64] },
        { type: "plant",       file: "PlantGadget.qml",      title: "Plant",           glyph: "󰌪", desc: "Grows while you work; water it",           home: [12, 346] },
        { type: "lavaLamp",    file: "LavaLampGadget.qml",   title: "Lava lamp",       glyph: "󱠂", desc: "Metaballs in a glass lamp",                home: [194, 354] },
        { type: "photo",       file: "PhotoGadget.qml",      title: "AquaFrame",       glyph: "󰋩", desc: "Slideshow of ~/Pictures",                  home: [356, 64] },
        { type: "bubbles",     file: "BubbleCounter.qml",    title: "Bubble meter",    glyph: "󰇷", desc: "Every bubble you've popped",               home: [1190, 490] },
        { type: "mascot",      file: "MascotGadget.qml",     title: "Drip",            glyph: "󰖌", desc: "A droplet who dresses for the weather",    home: [356, 562] },
        { type: "happiness",   file: "HappinessGadget.qml",  title: "Mood orb",        glyph: "󰱫", desc: "How the desktop is feeling",               home: [192, 620] }
    ]
    function info(type) { return catalogue.find(c => c.type === type) || null }
    function fileFor(type) {
        if (type === "custom") return Qt.resolvedUrl("../widgets/CustomGadget.qml")
        const c = info(type)
        return c ? Qt.resolvedUrl("../widgets/" + c.file) : ""
    }
    function title(inst) {
        if (!inst) return ""
        if (inst.type === "custom") return (inst.spec && inst.spec.name) || "Custom gadget"
        const c = info(inst.type); return c ? c.title : inst.type
    }

    // ── instances ────────────────────────────────────────────────────────
    function newUid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36) }
    function list() { return a.instances.map(i => ({ uid: i.uid, type: i.type, title: title(i), x: i.x, y: i.y })) }
    function get(uid) { return a.instances.find(i => i.uid === uid) || null }
    function screenWidth() { const s = Screens.main; return s ? s.width : 1600 }
    // the screen a gadget sits on (an unplugged one's go to the main screen)
    function screenOf(uid) { const i = get(uid); return Screens.nameOrMain(i ? i.screen : "") }
    function onScreen(name) { return a.instances.some(i => Screens.nameOrMain(i.screen) === name) }
    function moveToScreen(uid, scr) {
        if (!scr) return
        persist(a.instances.map(i => i.uid !== uid ? i : Object.assign({}, i, {
            screen: scr.name,
            x: Math.max(0, Math.min(i.x, scr.width - 120)), y: Math.max(0, Math.min(i.y, scr.height - 120)) })))
        Sound.play("swoosh", 0.5)
    }
    function homeOf(type) {
        const c = info(type); if (!c) return [200, 200]
        return [c.home[0] < 0 ? screenWidth() + c.home[0] : c.home[0], c.home[1]]
    }
    function persist(list) { a.instances = list; file_.writeAdapter() }

    function add(type, spec, x, y) {
        if (type !== "custom" && !info(type)) return ""
        const h = homeOf(type)
        const inst = { uid: newUid(), type: type, x: Math.round(x !== undefined ? x : h[0]), y: Math.round(y !== undefined ? y : h[1]),
                       screen: Screens.many && Ui.focusedScreen ? Ui.focusedScreen.name : "" }
        if (type === "custom") { const sp = spec || blankSpec(); inst.spec = sanitize(sp, sp.trusted === true) }
        persist(a.instances.concat([inst]))
        model.append({ uid: inst.uid, type: inst.type })
        Sound.play("drop", 0.5)
        return inst.uid
    }
    function remove(uid) {
        persist(a.instances.filter(i => i.uid !== uid))
        for (let i = 0; i < model.count; i++) if (model.get(i).uid === uid) { model.remove(i); break }
        Sound.play("bubble", 0.6)
    }
    function move(uid, x, y) {
        persist(a.instances.map(i => i.uid === uid ? Object.assign({}, i, { x: Math.round(x), y: Math.round(y) }) : i))
    }
    signal relocated(string uid, real x, real y)
    // put every built-in back at its default spot (custom gadgets stay put)
    function tidy() {
        const seen = {}
        persist(a.instances.map(i => {
            if (i.type === "custom") return i
            const n = seen[i.type] = (seen[i.type] || 0) + 1
            const h = homeOf(i.type)
            const o = Object.assign({}, i, { x: h[0] + (n - 1) * 30, y: h[1] + (n - 1) * 30 })
            relocated(o.uid, o.x, o.y)
            return o
        }))
        Sound.play("swoosh", 0.6)
    }
    function update(uid, spec) {
        persist(a.instances.map(i => i.uid === uid ? Object.assign({}, i, { spec: sanitize(spec, spec.trusted === true) }) : i))
        rev++
    }
    function approve(uid) {
        const i = get(uid); if (!i || !i.spec) return
        update(uid, Object.assign({}, i.spec, { trusted: true }))
    }
    function duplicate(uid) {
        const i = get(uid); if (!i) return ""
        return add(i.type, i.spec ? JSON.parse(JSON.stringify(i.spec)) : undefined, i.x + 28, i.y + 28)
    }

    // ── custom gadget spec ───────────────────────────────────────────────
    readonly property var kinds: ["pod", "capsule", "rounded", "tv", "dome", "pebble"]
    readonly property var lineKinds: ["text", "command", "meter", "graph"]
    function blankSpec() {
        return {
            name: "My gadget",
            body: { kind: "pod", color: "#00BFEA", size: "m" },
            lines: [
                { kind: "text", text: "HELLO", px: 2 },
                { kind: "command", command: "date +%H:%M:%S", interval: 1, px: 1 }
            ],
            buttons: [ { glyph: "󰐊", label: "Say hi", command: "notify-send AQUA 'Hello from a gadget'" } ],
            led: { command: "", match: "", color: "#5CFF6A" },
            trusted: true
        }
    }
    // arrays read back through JsonAdapter are list types, not JS arrays
    function arr(v) { return v && typeof v === "object" && typeof v.length === "number" ? Array.prototype.slice.call(v) : [] }
    function str(v, n) { return (typeof v === "string" ? v : v === undefined || v === null ? "" : String(v)).slice(0, n) }
    function num(v, lo, hi, d) { const x = Number(v); return isFinite(x) ? Math.max(lo, Math.min(hi, x)) : d }
    function colour(v, d) { return typeof v === "string" && /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(v) ? v : d }
    // Keep only the fields a custom gadget understands, with sane limits.
    function sanitize(s, trusted) {
        s = s || {}
        const b = s.body || {}
        const out = {
            name: str(s.name, 40) || "Custom gadget",
            body: {
                kind: kinds.indexOf(b.kind) >= 0 ? b.kind : "pod",
                color: colour(b.color, "#00BFEA"),
                size: ["s", "m", "l"].indexOf(b.size) >= 0 ? b.size : "m"
            },
            lines: arr(s.lines).slice(0, 6).map(l => ({
                kind: lineKinds.indexOf(l && l.kind) >= 0 ? l.kind : "text",
                text: str(l && l.text, 120),
                command: str(l && l.command, 600),
                interval: num(l && l.interval, 1, 3600, 5),
                px: (l && l.px === 2) ? 2 : 1
            })),
            buttons: arr(s.buttons).slice(0, 4).map(x => ({
                glyph: str(x && x.glyph, 4) || "󰐊",
                label: str(x && x.label, 40),
                command: str(x && x.command, 600)
            })),
            led: {
                command: str(s.led && s.led.command, 600),
                match: str(s.led && s.led.match, 60),
                color: colour(s.led && s.led.color, "#5CFF6A")
            },
            trusted: trusted === true
        }
        return out
    }
    function commandsOf(spec) {
        if (!spec) return []
        const c = []
        for (const l of spec.lines || []) if (l.kind !== "text" && l.command) c.push(l.command)
        for (const b of spec.buttons || []) if (b.command) c.push(b.command)
        if (spec.led && spec.led.command) c.push(spec.led.command)
        return c
    }

    // ── JSON in and out ──────────────────────────────────────────────────
    function exportObject(uid) {
        const i = get(uid); if (!i) return null
        const o = { format: "aqua-gadget", version: formatVersion }
        if (i.type !== "custom") { o.type = i.type; return o }
        const s = JSON.parse(JSON.stringify(i.spec)); delete s.trusted
        return Object.assign(o, { type: "custom" }, s)
    }
    function slug(t) { return (t || "gadget").toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "gadget" }
    // Writes ~/.config/aqua/gadgets/<name>.json and copies the JSON to the clipboard.
    function exportGadget(uid) {
        const o = exportObject(uid); if (!o) return ""
        const json = JSON.stringify(o, null, 2) + "\n"
        const name = slug(o.type === "custom" ? o.name : title(get(uid))) + ".json"
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && printf "%s" "$2" > "$1/$3" && printf "%s" "$2" | wl-copy && notify-send -a AQUA -i document-save "Gadget exported" "$1/$3 (also copied to the clipboard)"',
                                 "sh", libraryDir, json, name])
        return libraryDir + "/" + name
    }
    // Parses aqua-gadget JSON. Never trusted: custom gadgets come back with
    // trusted=false and the list of commands they would run.
    function parse(text) {
        let o
        try { o = JSON.parse(text) } catch (e) { return { ok: false, error: "Not valid JSON" } }
        if (!o || typeof o !== "object" || o.format !== "aqua-gadget") return { ok: false, error: "Not an aqua-gadget file" }
        if (o.type && o.type !== "custom") {
            if (!info(o.type)) return { ok: false, error: "Unknown gadget type: " + o.type }
            return { ok: true, type: o.type, title: info(o.type).title, commands: [] }
        }
        const spec = sanitize(o, false)
        return { ok: true, type: "custom", spec: spec, title: spec.name, commands: commandsOf(spec) }
    }
    function addParsed(p, x, y, approved) {
        if (!p || !p.ok) return ""
        if (p.type !== "custom") return add(p.type, undefined, x, y)
        return add("custom", Object.assign({}, p.spec, { trusted: approved === true }), x, y)
    }

    // `qs -c aqua ipc call aqua importGadget <file>`: adds it, untrusted
    function importFile(path) { impProc.path = path; impProc.running = true }
    Process {
        id: impProc
        property string path: ""
        command: ["head", "-c", "65536", path]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = st.parse(text)
                if (!p.ok) { Quickshell.execDetached(["notify-send", "-a", "AQUA", "Couldn't import gadget", p.error]); return }
                const uid = st.addParsed(p, undefined, undefined, p.commands.length === 0)
                if (p.commands.length) Ui.openStudio("edit", uid)
            }
        }
    }

    Process {
        id: libProc
        command: ["sh", "-c", 'mkdir -p "$1"; for f in "$1"/*.json; do [ -f "$f" ] || continue; printf "\\036%s\\037" "$f"; head -c 65536 "$f"; done', "sh", st.libraryDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const rec of text.split("\u001e")) {
                    if (!rec) continue
                    const k = rec.indexOf("\u001f")
                    const path = rec.slice(0, k)
                    out.push(Object.assign({ path: path, file: path.split("/").pop() }, st.parse(rec.slice(k + 1))))
                }
                st.library = out
            }
        }
    }
    function refreshLibrary() { if (!libProc.running) libProc.running = true }

    // ── storage + first-run migration ────────────────────────────────────
    function rebuildModel() {
        model.clear()
        for (const i of a.instances) if (i.type === "custom" || info(i.type)) model.append({ uid: i.uid, type: i.type })
        ready = true
    }
    // First run: every built-in that was switched on in settings.json, at
    // its old saved position or its default home.
    function migrate() {
        const list = []
        for (const c of catalogue) {
            if (Config.data.widgets[c.type] === false) continue
            const p = GadgetState.pos(c.type), h = homeOf(c.type)
            list.push({ uid: newUid(), type: c.type, x: p ? p.x : h[0], y: p ? p.y : h[1] })
        }
        persist(list)
        rebuildModel()
    }
    FileView {
        id: file_
        path: st.file
        blockWrites: false
        onLoaded: if (!st.ready) st.rebuildModel()   // only once: later reloads must not rebuild the desktop
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) st.migrate() }
        JsonAdapter { id: a; property var instances: [] }
    }
}
