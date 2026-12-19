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
Singleton {
    id: w
    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/aqua/wallpapers"
    readonly property string defaultName: "globe-ocean"
    property var names: []          // collection
    property var folderImages: []   // absolute paths from the wallpaper folder
    readonly property var all: names.concat(folderImages)
    property int rotation: 0
    property int revision: 0        // bumped when graded versions replace an image
    readonly property string current: {
        if (all.length === 0) return ""
        const pick = Config.data.wallpaper
        if (pick && pick !== "auto" && all.includes(pick)) return pick
        if (pick === "auto") return all[rotation % all.length]
        return names.includes(defaultName) ? defaultName : all[0]
    }
    // these test `current` itself, not a separate isFile property: when the
    // pick changes, a binding calling image() can run before isFile catches up
    readonly property bool isFile: current.startsWith("/")
    readonly property string folder: current && !current.startsWith("/") ? dir + "/" + current : ""
    function image(phase) {
        if (!current) return ""
        if (current.startsWith("/")) return "file://" + current
        return "file://" + folder + "/" + phase + ".jpg" + (revision ? "?r=" + revision : "")
    }
    function thumb(entry) { return entry.startsWith("/") ? "file://" + entry : "file://" + dir + "/" + entry + "/day.jpg" + (revision ? "?r=" + revision : "") }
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
        prep.command = ["bash", "-c",
            'set -e; src="$1"; name="$2"; dir="$3"\n'
            + 'mkdir -p "$dir/src" "$dir/$name.tmp"\n'
            + 'cp -f "$src" "$dir/src/$name.${src##*.}"\n'
            + 'magick "$src" -auto-orient -resize "2880x1800^" -gravity center -extent 2880x1800 -quality 92 "$dir/$name.tmp/day.jpg"\n'
            + 'for p in dawn golden dusk night; do cp "$dir/$name.tmp/day.jpg" "$dir/$name.tmp/$p.jpg"; done\n'
            + 'mv "$dir/$name.tmp" "$dir/$name"',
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
    Process {
        id: picker
        command: ["zenity", "--file-selection", "--title=AQUA · Choose a wallpaper",
                  "--file-filter=Images | *.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG *.WEBP"]
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) w.addFile(f) } }
    }
    Process {
        id: prep
        property string name: ""
        stderr: StdioCollector { id: prepErr }
        onExited: code => {
            w.adding = false
            if (code === 0) {
                w.pendingPick = prep.name
                w.gradeQueue = w.gradeQueue.concat([prep.name]); w.gradeNext()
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
        command: ["zenity", "--file-selection", "--directory", "--title=AQUA · Choose a wallpaper folder"]
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) Config.set("wallpaperFolder", f) } }
    }
    Process {
        id: folderScan
        command: ["sh", "-c", '[ -d "$1" ] || exit 0; find "$1" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) | sort | head -200',
                  "sh", Config.data.wallpaperFolder || ""]
        stdout: StdioCollector { onStreamFinished: w.folderImages = Config.data.wallpaperFolder ? text.split("\n").filter(s => s.length) : [] }
    }
    readonly property string watchedFolder: Config.data.wallpaperFolder || ""
    onWatchedFolderChanged: { folderImages = []; folderScan.running = true }

    // ── the collection's water effects ───────────────────────────────────
    readonly property var defaultMeta: ({ waterline: -1, glints: [], spouts: [], bubbleZone: [0, 0.6, 1, 1], swimZone: [0, 0.7, 1, 0.93] })
    property var meta: defaultMeta
    onFolderChanged: meta = defaultMeta     // until (and unless) its meta.json loads

    Process {
        id: scan
        command: ["sh", "-c", "for d in \"$1\"/*/; do case \"$d\" in *.tmp/) continue;; esac; [ -f \"$d/day.jpg\" ] && basename \"$d\"; done", "sh", w.dir]
        stdout: StdioCollector { onStreamFinished: w.names = text.split("\n").filter(s => s.length) }
    }
    FileView {
        path: w.folder ? w.folder + "/meta.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { w.meta = Object.assign({}, w.defaultMeta, JSON.parse(text())) } catch (e) {} }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { scan.running = true; if (w.watchedFolder) folderScan.running = true } }
    Timer { interval: (Config.data.rotateHours || 3) * 3600 * 1000; running: w.all.length > 1; repeat: true; onTriggered: w.next() }
}
