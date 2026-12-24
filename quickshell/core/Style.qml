pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The style engine. A style is one JSON pack that sets every layer of the
// look at once: palette, glass material, corner shape, fonts, motion,
// wallpaper particles, sound voice, window tint and wallpapers. Theme reads
// the active pack; everything else reads Theme.
//
// Packs ship in quickshell/styles/<id>.json. Your own go in
// ~/.config/aqua/styles/<id>.json and win over a shipped pack of the same id.
// A pack only has to give what it changes: everything it leaves out comes
// from `defaults` below, which is the AQUA look itself.
Singleton {
    id: st

    readonly property string builtinDir: Quickshell.shellDir + "/styles"
    readonly property string userDir: Config.dir + "/styles"
    readonly property string id: Config.data.style || "aqua"

    // Frutiger Aqua: the look AQUA had before it had styles. Keep these in
    // step with styles/aqua.json (tests/styles checks they match).
    readonly property var defaults: ({
        name: "Frutiger Aqua",
        light: false,      // light glass and dark text
        palette: {
            aqua: "#00BFEA", ocean: "#007ACD", mint: "#79D9B0", lime: "#B9ED73",
            ice: "#E6FAFF", glass: "#FFFFFF", teal: "#147F91", sky: "#A4B9F4",
            abyss: "#04263F", deep: "#0A3D62", sunGold: "#FFE38A", coral: "#FF8A7A",
            text: "#FFFFFF", textDim: [1, 1, 1, 0.72], textDark: "#063A5A", onAccent: "#FFFFFF",
            textShadow: [0.0, 0.18, 0.35, 0.65]
        },
        accent: "#00BFEA", accent2: "#79D9B0",
        glass: {
            tint: [0.86, 0.96, 1.0], alpha: 0.30,          // the light glass
            deep: [0.02, 0.20, 0.33], deepAlpha: 0.55,      // the darker glass
            inner: [0.0, 0.48, 0.80, 0.35],
            stroke: [1, 1, 1, 0.65], strokeDim: [1, 1, 1, 0.28],
            shadow: [0.0, 0.12, 0.25, 0.45],
            clarity: 0.16,   // how much the glass-clarity slider thins it
            gloss: 1.0,      // the bright reflection over the top half
            glow: 1.0,       // the accent light rising from the bottom edge
            rim: 1.0,        // the faint inner rim
            gradient: 1.0    // 1 = lit from above, 0 = one flat colour
        },
        shape: { radius: 1.0 },
        type: { ui: "Open Sans", display: "Nunito" },
        motion: { speed: 1.0 },
        particles: { kind: "bubbles" },   // bubbles | embers | leaves | petals | motes | facets | none
        sounds: "",                       // a voice folder in the sounds dir; "" = the original set
        windows: "sky",                   // the window-glass palette (WindowRules: sky … ember, graphite, amber)
        wallpapers: ["globe-ocean", "aqua-wall", "aqua-second"],   // sets made by wallpapers/styles.sh
        grade: {}                        // how styles.sh colours them (default: AQUA cyan)
    })

    // the active pack, as read from its file (merged over the defaults)
    property var loaded: ({})
    readonly property var pack: merge(defaults, loaded)
    readonly property string name: pack.name

    // every pack found: [{id, name, description, swatch, accent, accent2, wallpapers, user, path}]
    property var list: []

    // emitted by apply(), so services can follow (wallpaper, window tint)
    signal applied(string id, bool wantsWallpaper)

    function merge(a, b) {
        const out = {}
        for (const k in a) out[k] = a[k]
        for (const k in b) {
            const v = b[k]
            out[k] = (v && typeof v === "object" && !Array.isArray(v) && a[k] && typeof a[k] === "object" && !Array.isArray(a[k]))
                     ? merge(a[k], v) : v
        }
        return out
    }

    function info(id) { return list.find(p => p.id === id) || null }

    // Switch style. Each style remembers your accent and window palette, so
    // coming back to one brings back what you chose there; a style you
    // haven't used yet starts from its pack. The wallpaper is only touched
    // when you let styles change it (settings: styleWallpaper): then a style
    // also remembers the wallpaper you had in it. Services hear
    // `applied(id, wantsWallpaper)`: true = pick this style's own set.
    function apply(id) {
        const p = info(id)
        if (!p) rescan()     // a pack added just now? it's there on the next try
        if (!p || patcher.running) return false
        const d = Config.data
        const mem = Object.assign({}, st.memory)
        const was = mem[st.id] || {}
        mem[st.id] = { accent: d.accent, accentSecondary: d.accentSecondary, aquaStyle: d.windows.aquaStyle,
                       wallpaper: d.styleWallpaper ? d.wallpaper : was.wallpaper }
        const back = p.id === st.id ? null : mem[p.id]
        const patch = { style: p.id, windows: {} }
        if (back) {
            patch.accent = back.accent; patch.accentSecondary = back.accentSecondary
            if (back.aquaStyle) patch.windows.aquaStyle = back.aquaStyle
        } else {
            if (p.accent) patch.accent = p.accent
            if (p.accent2) patch.accentSecondary = p.accent2
            if (typeof p.windows === "string") patch.windows.aquaStyle = p.windows
        }
        let wants = false
        if (d.styleWallpaper) {
            if (back && back.wallpaper) patch.wallpaper = back.wallpaper
            else wants = true
        }
        st.memory = mem
        memFile.setText(JSON.stringify(mem, null, 1) + "\n")
        return write(patch, p.id, wants)
    }

    // Change several settings at once, as one write to settings.json:
    // setting keys one by one on the live settings races the file's own
    // save-and-reload, and loses some. With `id`, `applied` follows.
    function write(patch, id, wants) {
        if (patcher.running) return false
        patcher.wants = !!wants
        patcher.target = id || ""
        patcher.command = ["python3", "-I", "-c", `
import json, sys
path, patch = sys.argv[1], json.loads(sys.argv[2])
d = json.load(open(path))
for k, v in patch.items():
    if isinstance(v, dict): d.setdefault(k, {}).update(v)
    else: d[k] = v
with open(path, "r+") as f:
    f.seek(0); f.write(json.dumps(d, indent=4) + "\\n"); f.truncate()
`, Config.dir + "/settings.json", JSON.stringify(patch)]
        patcher.running = true
        return true
    }
    function remember(key, value) {
        const mem = Object.assign({}, st.memory); mem[key] = value
        st.memory = mem
        memFile.setText(JSON.stringify(mem, null, 1) + "\n")
    }
    Process {
        id: patcher
        property bool wants: false
        property string target: ""
        // once the settings have reloaded with the new style, services follow
        onExited: code => { if (code === 0 && patcher.target) follow.restart() }
    }
    Timer { id: follow; interval: 400; onTriggered: st.applied(patcher.target, patcher.wants) }

    readonly property string path: {
        const p = info(id)
        return p ? p.path : builtinDir + "/" + id + ".json"
    }
    FileView {
        path: st.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { st.loaded = JSON.parse(text()) } catch (e) { console.warn("style " + st.id + ": " + e); st.loaded = {} } }
        onLoadFailed: st.loaded = {}
    }

    // per style: the accent, wallpaper and window palette you had there
    property var memory: ({})
    FileView {
        id: memFile
        path: Config.stateDir + "/style-memory.json"
        printErrors: false
        onLoaded: { try { st.memory = JSON.parse(text()) } catch (e) { st.memory = {} } }
    }

    // the list: read every pack's header with one small script
    Process {
        id: scan
        command: ["python3", "-I", "-c", `
import json, sys, glob, os
out = {}
for d, user in ((sys.argv[1], False), (sys.argv[2], True)):
    for f in sorted(glob.glob(os.path.join(d, "*.json"))):
        try: p = json.load(open(f))
        except Exception: continue
        i = p.get("id") or os.path.basename(f)[:-5]
        pal = p.get("palette", {})
        out[i] = {"id": i, "name": p.get("name", i), "description": p.get("description", ""),
                  "path": f, "user": user, "order": p.get("order", 50),
                  "accent": p.get("accent"), "accent2": p.get("accent2"),
                  "swatch": [pal.get(k) for k in ("abyss", "ocean", "aqua", "lime")],
                  "windows": p.get("windows", "sky"), "wallpapers": p.get("wallpapers", [])}
print(json.dumps(sorted(out.values(), key=lambda x: (x["order"], x["name"]))))
`, st.builtinDir, st.userDir]
        // the list is only replaced when it really changed: everything that
        // depends on it (the wallpapers among them) is worked out again then
        stdout: StdioCollector { onStreamFinished: {
            if (text === st.listText) return
            try { st.list = JSON.parse(text); st.listText = text } catch (e) {}
        } }
    }
    property string listText: ""
    function rescan() { scan.running = true }
    onIdChanged: if (list.length && !info(id)) rescan()
    // often while you can see the list, seldom otherwise
    readonly property bool shown: Ui.settings || Ui.setup
    onShownChanged: if (shown) rescan()
    Timer { interval: st.shown ? 60000 : 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: st.rescan() }
}
