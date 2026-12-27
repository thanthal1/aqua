pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Wallpapers come from two places:
//
//  - the collection: folders in ~/.local/share/aqua/wallpapers holding a
//    time-of-day set (dawn/day/golden/dusk/night.jpg, plus meta.json for the
//    water effects). wallpapers/process.sh grades a photo into one.
//  - a wallpaper folder you choose (settings.wallpaperFolder): its images
//    are used as they are, with no time-of-day versions (grading takes a
//    minute or two an image, too long for a folder of them).
//
// settings.wallpaper is a collection name, an image path from the folder,
// or "auto" to rotate through both every rotateHours.
//
// Wallpapers can move: a GIF, an animated WebP or a video (mp4, webm, mkv,
// mov) plays silently and loops. Added to the collection, it keeps its
// motion file (meta.json "motion") beside still frames for the lock screen,
// the login screen and the thumbnails; it has no time-of-day versions.
Singleton {
    id: w
    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/aqua/wallpapers"
    readonly property string defaultName: "globe-ocean"
    property var names: []          // collection
    property var folderImages: []   // absolute paths from the wallpaper folder
    // A style's own sets (wallpapers/styles.sh makes them) are only offered,
    // and only rotated through, when you let styles change the wallpaper.
    readonly property var styleSets: {
        const s = []
        for (const p of Style.list) for (const n of (p.wallpapers || [])) if (n !== defaultName) s.push(n)
        return s
    }
    readonly property var styleOwn: { const p = Style.info(Style.id); return p ? (p.wallpapers || []).filter(n => names.includes(n)) : [] }
    readonly property bool followStyle: Config.data.styleWallpaper && styleOwn.length > 0
    readonly property var mine: names.filter(n => !styleSets.includes(n))
    // what the picker shows: yours, the folder's, and the style's own if it may
    readonly property var all: (followStyle ? styleOwn.filter(n => !mine.includes(n)).concat(mine) : mine).concat(folderImages)
    // what "auto" rotates through
    readonly property var pool: followStyle ? styleOwn : mine.concat(folderImages)
    property int rotation: 0
    property int revision: 0        // bumped when graded versions replace an image
    readonly property string current: {
        const pick = Config.data.wallpaper
        // a set you picked yourself stays, even a style's
        if (pick && pick !== "auto" && (names.includes(pick) || folderImages.includes(pick))) return pick
        if (pick === "auto" && pool.length) return pool[rotation % pool.length]
        if (all.length === 0) return ""
        return names.includes(defaultName) ? defaultName : all[0]
    }
    // these test `current` itself, not a separate isFile property: when the
    // pick changes, a binding calling image() can run before isFile catches up
    readonly property bool isFile: current.startsWith("/")
    readonly property string folder: current && !current.startsWith("/") ? dir + "/" + current : ""
    // ── motion ───────────────────────────────────────────────────────────
    readonly property var videoExt: ["mp4", "webm", "mkv", "mov", "m4v", "avi", "ogv"]
    property var animatedFiles: []      // folder WebPs that are animated (found by the scan)
    property var movingSets: []         // collection sets with a motion file
    // "video", "animated" or "still", for a wallpaper entry (for the thumbnails)
    function entryKind(entry) {
        if (entry.startsWith("/")) return kindOf(entry)
        return movingSets.includes(entry) ? "moving" : "still"
    }
    function ext(path) { const m = /\.([^./?]+)(\?.*)?$/.exec(path || ""); return m ? m[1].toLowerCase() : "" }
    // "video", "animated" or "still", for a path or file:// url
    function kindOf(path) {
        const p = (path || "").toString().replace(/^file:\/\//, "").replace(/\?.*$/, "")
        const e = ext(p)
        if (videoExt.includes(e)) return "video"
        if (e === "gif" || animatedFiles.includes(p)) return "animated"
        if (e === "webp" && p.endsWith("/motion.webp")) return "animated"
        return "still"
    }
    readonly property bool moving: kindOf(image("day")) !== "still"
    // stills of folder animations and videos, for the lock screen and login
    property var stills: ({})           // path → still jpg

    // a screen's own wallpaper (Settings › Displays), if it's still there
    function entryFor(screenName) {
        const e = Screens.pref(screenName, "wallpaper", "")
        return e && (names.includes(e) || folderImages.includes(e)) ? e : current
    }
    // image() for any entry, given that entry's meta.json
    function imageOf(entry, phase, m) {
        if (!entry) return ""
        if (!Config.data.wallpaperDaylight) phase = "day"
        if (entry.startsWith("/")) return "file://" + entry
        if (m && m.motion) return "file://" + dir + "/" + entry + "/" + m.motion
        return "file://" + dir + "/" + entry + "/" + phase + ".jpg" + (revision ? "?r=" + revision : "")
    }
    function image(phase) {
        if (!current) return ""
        if (!Config.data.wallpaperDaylight) phase = "day"
        if (current.startsWith("/")) return "file://" + current
        if (meta.motion && meta._folder === folder) return "file://" + folder + "/" + meta.motion
        return "file://" + folder + "/" + phase + ".jpg" + (revision ? "?r=" + revision : "")
    }
    // Thumbnails for Settings are small copies made once, in the background,
    // into ~/.cache/aqua/wallpaper-thumbs (named by path, size and mtime, so a
    // regraded or replaced image gets a fresh one). Decoding full-size photos
    // for every card made a folder of big images clog the UI.
    // how a wallpaper sits on screen (see components/WallpaperImage.qml)
    readonly property var layout: layoutOf(current)
    function layoutOf(entry) {
        const l = (Config.data.wallpaperLayouts || {})[entry] || {}
        return { fit: l.fit || "fill", x: l.x === undefined ? 0.5 : l.x, y: l.y === undefined ? 0.5 : l.y, zoom: l.zoom || 1 }
    }
    function setLayout(entry, l) {
        if (!entry) return
        const all = Object.assign({}, Config.data.wallpaperLayouts || {})
        const clean = { fit: l.fit || "fill",
                        x: Math.round(Math.max(0, Math.min(1, l.x)) * 1000) / 1000,
                        y: Math.round(Math.max(0, Math.min(1, l.y)) * 1000) / 1000,
                        zoom: Math.round(Math.max(1, Math.min(4, l.zoom || 1)) * 100) / 100 }
        if (clean.fit === "fill" && clean.x === 0.5 && clean.y === 0.5 && clean.zoom === 1) delete all[entry]
        else all[entry] = clean
        Config.set("wallpaperLayouts", all)
    }
    // Where a wallpaper's water starts: 0–1 down the picture, 0 when all of it
    // is underwater, -1 for no water. A picture has none until you, or its
    // meta.json, say otherwise.
    function waterOf(entry, m) {
        const own = (Config.data.wallpaperWater || {})[entry]
        const v = typeof own === "number" ? own : m ? m.waterline : undefined
        return typeof v === "number" ? v : -1
    }
    function setWater(entry, v) {       // null: back to what the wallpaper says
        if (!entry) return
        const all = Object.assign({}, Config.data.wallpaperWater || {})
        if (v === null) delete all[entry]; else all[entry] = Math.round(v * 1000) / 1000
        Config.set("wallpaperWater", all)
    }
    // The same for each screen as it is now, framing and all, told by its
    // wallpaper (wallpaper/Wallpaper.qml): 0–1 down the screen, below 0 all
    // underwater, 1 and up no water.
    property var surfaces: ({})
    function tell(screenName, y) {
        if (surfaces[screenName] === y) return
        const all = Object.assign({}, surfaces); all[screenName] = y; surfaces = all
    }
    // fish need some depth to swim in
    function deepEnough(y, height) { return y < 1 && (1 - Math.max(0, y)) * height > 230 }
    // a still picture of what's showing: the wallpaper itself, or a frame of it
    function still(phase) {
        if (!current) return ""
        if (!Config.data.wallpaperDaylight) phase = "day"
        if (current.startsWith("/")) {
            if (kindOf(current) === "still") return "file://" + current
            return stills[current] ? "file://" + stills[current] : ""
        }
        return "file://" + folder + "/" + phase + ".jpg" + (revision ? "?r=" + revision : "")
    }
    function source(entry) { return entry.startsWith("/") ? entry : dir + "/" + entry + "/day.jpg" }
    function thumb(entry) { const t = thumbs[source(entry)]; return t ? "file://" + t : "" }
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/aqua/wallpaper-thumbs"
    property var thumbs: ({})       // source path → thumbnail path
    property var thumbBatch: ({})
    property bool thumbAgain: false
    property var thumbMade: ({})    // source path → the size and mtime its thumbnail was made from
    // One `stat` looks at every file, and only new or changed ones go on to
    // the script. (It used to start four programs per wallpaper each time.)
    function checkThumbs() {
        if (stats.running || thumber.running) { thumbAgain = true; return }
        const files = all.map(source)
        if (!files.length) return
        stats.command = ["stat", "-c", "%s-%Y|%n", "--"].concat(files)
        stats.running = true
    }
    Process {
        id: stats
        stdout: StdioCollector { onStreamFinished: {
            const todo = []
            for (const line of text.split("\n")) {
                const i = line.indexOf("|")
                if (i < 1) continue
                const sig = line.slice(0, i), f = line.slice(i + 1)
                if (w.thumbMade[f] === sig) continue
                w.thumbMade[f] = sig
                todo.push(f, Qt.md5(f + "|" + sig).toString().slice(0, 20))
            }
            if (todo.length) w.makeThumbs(todo)
        } }
        onExited: if (!thumber.running) w.thumbsDone()
    }
    function thumbsDone() { if (thumbAgain) { thumbAgain = false; Qt.callLater(checkThumbs) } }
    // todo: path, thumbnail name, path, thumbnail name…
    function makeThumbs(todo) {
        thumber.command = ["bash", "-c",
            'out="$1"; shift; [ -d "$out" ] || mkdir -p "$out"\n'
            + 'while [ $# -ge 2 ]; do f="$1"; k="$2"; shift 2; [ -f "$f" ] || continue\n'
            + '  t="$out/$k.jpg"; s=""\n'
            + '  case "${f,,}" in\n'
            // a video: a representative frame; a GIF or WebP: its first. Both
            // also get a screen-sized still for the lock and login screens.
            + '    *.mp4|*.webm|*.mkv|*.mov|*.m4v|*.avi|*.ogv) s="$out/$k-still.jpg"\n'
            + '      [ -s "$s" ] || nice -n 15 ffmpeg -v error -nostdin -i "$f" -vf "thumbnail=40,scale=1600:-2" -frames:v 1 -y "$s" 2>/dev/null || continue ;;\n'
            + '    *.gif|*.webp) s="$out/$k-still.jpg"\n'
            + '      [ -s "$s" ] || nice -n 15 magick "$f[0]" -auto-orient -resize "1600x1600>" -quality 88 "$s" 2>/dev/null || continue ;;\n'
            + '  esac\n'
            + '  [ -s "$t" ] || nice -n 15 magick -define jpeg:size=640x400 "${s:-$f}[0]" -auto-orient -thumbnail "320x200^" -gravity center -extent 320x200 -quality 82 "$t" 2>/dev/null || continue\n'
            + '  printf "%s\\t%s\\t%s\\n" "$f" "$t" "$s"\n'
            + 'done',
            "sh", thumbDir].concat(todo)
        thumber.running = true
    }
    Process {
        id: thumber
        stdout: SplitParser { onRead: line => {
            const f = line.split("\t")
            if (f.length < 2 || !f[0]) return
            w.thumbBatch[f[0]] = f[1]
            if (f[2] && w.stills[f[0]] !== f[2]) { const s = Object.assign({}, w.stills); s[f[0]] = f[2]; w.stills = s }
            if (!thumbFlush.running) thumbFlush.start()
        } }
        onExited: { thumbFlush.stop(); w.flushThumbs(); w.thumbsDone() }
    }
    // hand new thumbnails to the grid in batches, not one rebuild per image
    function flushThumbs() {
        if (Object.keys(thumbBatch).length === 0) return
        thumbs = Object.assign({}, thumbs, thumbBatch); thumbBatch = ({})
    }
    Timer { id: thumbFlush; interval: 400; onTriggered: w.flushThumbs() }
    // (later: one change can work out `all` several times over)
    onAllChanged: Qt.callLater(checkThumbs)
    onRevisionChanged: Qt.callLater(checkThumbs)
    // a list only replaces the old one when it really changed: the rescan
    // used to rebuild every thumbnail card each time
    function same(a, b) { return a.length === b.length && a.every((x, i) => x === b[i]) }
    function label(entry) { return entry.startsWith("/") ? entry.split("/").pop() : entry }
    function next() { rotation += 1 }

    // ── adding an image ──────────────────────────────────────────────────
    // Two steps. First the image is fitted to the screen and copied into
    // all five time-of-day slots, so it's usable in a second or two. Then
    // process.sh grades the real dawn/golden/dusk/night versions in the
    // background (a minute or two) and they replace the copies.
    readonly property string processor: Quickshell.shellDir + "/../wallpapers/process.sh"
    property bool adding: false         // step one
    property string grading: ""         // name whose versions are being made
    property var gradeQueue: []
    property string addError: ""
    property string pendingPick: ""
    function add() { if (!adding && !picker.running) picker.running = true }
    function addFile(file) {
        const base = file.split("/").pop().replace(/\.[^.]+$/, "").toLowerCase()
                         .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "") || "wallpaper"
        let name = base, i = 2
        while (names.includes(name)) name = base + "-" + i++
        adding = true; addError = ""
        prep.name = name
        prep.motion = false
        // a GIF, animated WebP or video keeps its motion file; a frame of it
        // fills the time-of-day slots (prints "motion" so it isn't graded)
        prep.command = ["bash", "-c",
            'set -e; src="$1"; name="$2"; dir="$3"; ext="${src##*.}"; ext="${ext,,}"; t="$dir/$name.tmp"\n'
            + 'rm -rf "$t"; mkdir -p "$dir/src" "$t"\n'
            + 'motion=""\n'
            + 'case "$ext" in\n'
            + '  mp4|webm|mkv|mov|m4v|avi|ogv) motion=video ;;\n'
            + '  gif) motion=animated ;;\n'
            + '  webp) head -c 64 "$src" | grep -qa ANIM && motion=animated || true ;;\n'
            + 'esac\n'
            + 'if [ -n "$motion" ]; then\n'
            + '  cp -f "$src" "$t/motion.$ext"\n'
            + '  if [ "$motion" = video ]; then ffmpeg -v error -nostdin -i "$src" -vf thumbnail=40 -frames:v 1 -y "$t/frame.png"; else magick "$src[0]" "$t/frame.png"; fi\n'
            + '  frame="$t/frame.png"\n'
            + '  printf \'{"motion": "motion.%s"}\\n\' "$ext" > "$t/meta.json"\n'
            + 'else\n'
            + '  cp -f "$src" "$dir/src/$name.$ext"; frame="$src"\n'
            + 'fi\n'
            + 'magick "$frame" -auto-orient -resize "2880x1800^" -gravity center -extent 2880x1800 -quality 92 "$t/day.jpg"\n'
            + 'rm -f "$t/frame.png"\n'
            + 'for p in dawn golden dusk night; do cp "$t/day.jpg" "$t/$p.jpg"; done\n'
            + 'mv "$t" "$dir/$name"\n'
            + '[ -n "$motion" ] && echo motion || true',
            "sh", file, name, dir]
        prep.running = true
    }
    function gradeNext() {
        if (grade.running || gradeQueue.length === 0) return
        const name = gradeQueue[0]
        gradeQueue = gradeQueue.slice(1)
        grading = name
        // graded into a scratch folder, then copied over the placeholders, so
        // the wallpaper never reads a half-written file
        grade.command = ["bash", "-c",
            'set -e; name="$1"; dir="$2"; proc="$3"; tmp=$(mktemp -d); trap \'rm -rf "$tmp"\' EXIT\n'
            + 'grep -qs \'"motion"\' "$dir/$name/meta.json" && exit 0\n'      // it moves: nothing to grade
            + 'src=$(ls "$dir/src/$name".* | head -1)\n'
            + 'XDG_DATA_HOME="$tmp" bash "$proc" "$src" "$name" >/dev/null\n'
            + '[ -d "$dir/$name" ] && cp -f "$tmp/aqua/wallpapers/$name/"*.jpg "$dir/$name/"',
            "sh", name, dir, processor]
        grade.running = true
    }
    function remove(name) {
        if (!name || name === defaultName || name.startsWith("/")) return
        // to the trash, not deleted: a wallpaper is easy to want back
        Quickshell.execDetached(["sh", "-c", 'gio trash "$1/$2"; for f in "$1"/src/"$2".*; do [ -e "$f" ] && gio trash "$f"; done', "sh", dir, name])
        names = names.filter(n => n !== name)
        gradeQueue = gradeQueue.filter(n => n !== name)
        if (Config.data.wallpaper === name) Config.set("wallpaper", defaultName)
    }
    // Both pickers ask the desktop portal directly (scripts/pick.py) instead of
    // through zenity, which spent a GTK startup of its own before the chooser
    // even appeared. zenity stays as the fallback if there's no portal.
    readonly property string pick: Quickshell.shellDir + "/scripts/pick.py"
    function pickCommand(pyArgs, zenityArgs) {
        return ["sh", "-c", 'python3 "$0" "$@"; c=$?; [ $c -eq 3 ] || exit $c; exec ' + zenityArgs,
                pick].concat(pyArgs)
    }
    // the chooser is Files' (via the portal): hovering an add/choose button
    // starts Files in the background so the dialog opens sooner
    function warmPicker() { Apps.warm(Apps.byId("org.gnome.Nautilus")) }
    readonly property var pickPatterns: {
        const e = ["jpg", "jpeg", "png", "webp", "gif"].concat(videoExt)
        return e.map(x => "*." + x).concat(e.map(x => "*." + x.toUpperCase()))
    }
    Process {
        id: picker
        command: w.pickCommand(["--title", "AQUA · Choose a wallpaper", "--filter", "Pictures, animations and videos"].concat(w.pickPatterns),
                               "zenity --file-selection '--title=AQUA · Choose a wallpaper' '--file-filter=Pictures, animations and videos | " + w.pickPatterns.join(" ") + "'")
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) w.addFile(f) } }
    }
    Process {
        id: prep
        property string name: ""
        property bool motion: false
        stdout: StdioCollector { onStreamFinished: prep.motion = text.indexOf("motion") >= 0 }
        stderr: StdioCollector { id: prepErr }
        onExited: code => {
            w.adding = false
            if (code === 0) {
                w.pendingPick = prep.name
                // a moving wallpaper has no time-of-day versions to grade
                if (!prep.motion) { w.gradeQueue = w.gradeQueue.concat([prep.name]); w.gradeNext() }
                scan.running = true
            } else {
                w.addError = "Couldn't use that image: " + (prepErr.text.trim().split("\n").pop() || "it couldn't be read")
                Quickshell.execDetached(["rm", "-rf", w.dir + "/" + prep.name + ".tmp"])
            }
        }
    }
    Process {
        id: grade
        onExited: code => {
            if (code === 0) w.revision += 1
            w.grading = ""
            w.gradeNext()
        }
    }
    onNamesChanged: if (pendingPick && names.includes(pendingPick)) { Config.set("wallpaper", pendingPick); pendingPick = "" }

    // ── the wallpaper folder ─────────────────────────────────────────────
    function chooseFolder() { if (!folderPicker.running) folderPicker.running = true }
    function clearFolder() {
        if (Config.data.wallpaper.startsWith("/")) Config.set("wallpaper", defaultName)
        Config.set("wallpaperFolder", "")
    }
    Process {
        id: folderPicker
        command: w.pickCommand(["--directory", "--title", "AQUA · Choose a wallpaper folder"],
                               "zenity --file-selection --directory '--title=AQUA · Choose a wallpaper folder'")
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) Config.set("wallpaperFolder", f) } }
    }
    Process {
        id: folderScan
        // pictures, GIFs and videos; an animated WebP is marked (its ANIM chunk)
        command: ["sh", "-c", '[ -d "$1" ] || exit 0; find "$1" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.gif"'
                  + w.videoExt.map(x => ' -o -iname "*.' + x + '"').join("") + ' \\) | sort | head -200 | while IFS= read -r f; do '
                  + 'case "$f" in *.[wW][eE][bB][pP]) head -c 64 "$f" | grep -qa ANIM && { printf "%s\\tA\\n" "$f"; continue; } ;; esac; printf "%s\\n" "$f"; done',
                  "sh", Config.data.wallpaperFolder || ""]
        stdout: StdioCollector { onStreamFinished: {
            const rows = Config.data.wallpaperFolder ? text.split("\n").filter(s => s.length) : []
            const l = rows.map(r => r.split("\t")[0])
            const a = rows.filter(r => r.endsWith("\tA")).map(r => r.split("\t")[0])
            if (!w.same(a, w.animatedFiles)) w.animatedFiles = a
            if (!w.same(l, w.folderImages)) w.folderImages = l
            Qt.callLater(w.checkThumbs)     // a picture may have been replaced
        } }
    }
    // choosing a style brings its own wallpaper, if you let it
    Connections {
        target: Style
        function onApplied(id, wants) {
            if (!wants) return
            const p = Style.info(id)
            const own = p ? (p.wallpapers || []).filter(n => w.names.includes(n)) : []
            // "auto" already follows the style (it rotates through `pool`)
            if (own.length && Config.data.wallpaper !== "auto") Config.set("wallpaper", own[0])
        }
    }
    // the "Change the wallpaper with the style" switch. On: the style's own
    // set (or the one you last had in it) now; off: your own wallpaper back.
    function setFollowStyle(on) {
        const pick = Config.data.wallpaper
        if (on) {
            Style.remember("_yours", pick)
            const m = Style.memory[Style.id]
            const next = (m && m.wallpaper) || (styleOwn.length ? styleOwn[0] : "")
            Style.write(pick !== "auto" && next ? { styleWallpaper: true, wallpaper: next } : { styleWallpaper: true })
        } else {
            const yours = Style.memory._yours
            Style.write(yours ? { styleWallpaper: false, wallpaper: yours } : { styleWallpaper: false })
        }
    }
    readonly property string watchedFolder: Config.data.wallpaperFolder || ""
    onWatchedFolderChanged: { folderImages = []; folderScan.running = true }

    // ── the collection's water effects ───────────────────────────────────
    readonly property var defaultMeta: ({ glints: [], spouts: [] })
    property var meta: defaultMeta
    onFolderChanged: meta = defaultMeta     // until (and unless) its meta.json loads

    Process {
        id: scan
        // each set's name, and "<name>\tM" for one that moves
        command: ["sh", "-c", "for d in \"$1\"/*/; do case \"$d\" in *.tmp/) continue;; esac; [ -f \"$d/day.jpg\" ] || continue; "
                  + "if grep -qs '\"motion\"' \"$d/meta.json\"; then printf '%s\\tM\\n' \"$(basename \"$d\")\"; else basename \"$d\"; fi; done", "sh", w.dir]
        stdout: StdioCollector { onStreamFinished: {
            const rows = text.split("\n").filter(s => s.length)
            const l = rows.map(r => r.split("\t")[0])
            const m = rows.filter(r => r.endsWith("\tM")).map(r => r.split("\t")[0])
            if (!w.same(m, w.movingSets)) w.movingSets = m
            if (!w.same(l, w.names)) w.names = l
            Qt.callLater(w.checkThumbs)
        } }
    }
    FileView {
        path: w.folder ? w.folder + "/meta.json" : ""
        watchChanges: true
        printErrors: false
        // rewritten when the set is graded again (wallpapers/styles.sh): show the new pictures
        onFileChanged: { reload(); w.revision += 1 }
        onLoaded: { try { w.meta = Object.assign({}, w.defaultMeta, JSON.parse(text()), { _folder: w.folder }) } catch (e) {} }
    }
    // Look for new wallpapers often while you can see the list, seldom
    // otherwise, and at once when you pick one that isn't known yet.
    function rescan() { scan.running = true; if (watchedFolder) folderScan.running = true }
    readonly property bool shown: Ui.settings || Ui.setup
    onShownChanged: if (shown) rescan()
    readonly property string picked: Config.data.wallpaper
    onPickedChanged: if (picked && picked !== "auto" && !names.includes(picked) && !folderImages.includes(picked)) rescan()
    Timer { interval: w.shown ? 30000 : 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: w.rescan() }
    Timer { interval: (Config.data.rotateHours || 3) * 3600 * 1000; running: w.pool.length > 1; repeat: true; onTriggered: w.next() }
}
