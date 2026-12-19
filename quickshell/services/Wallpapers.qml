pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The wallpaper collection: every folder in ~/.local/share/aqua/wallpapers
// that wallpapers/process.sh produced (dawn/day/golden/dusk/night.jpg +
// meta.json). settings.wallpaper = "auto" rotates through them every
// rotateHours; a folder name pins one.
Singleton {
    id: w
    readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/aqua/wallpapers"
    property var names: []
    property int rotation: 0
    readonly property string current: {
        if (names.length === 0) return ""
        const pick = Config.data.wallpaper
        if (pick !== "auto" && names.includes(pick)) return pick
        return names[rotation % names.length]
    }
    readonly property string folder: current ? dir + "/" + current : ""
    function image(phase) { return folder ? "file://" + folder + "/" + phase + ".jpg" : "" }
    function next() { rotation += 1 }

    property var meta: ({ waterline: -1, glints: [], spouts: [], bubbleZone: [0, 0.6, 1, 1], swimZone: [0, 0.7, 1, 0.93] })

    Process {
        id: scan
        command: ["sh", "-c", "for d in \"$1\"/*/; do [ -f \"$d/day.jpg\" ] && basename \"$d\"; done", "sh", w.dir]
        stdout: StdioCollector { onStreamFinished: w.names = text.split("\n").filter(s => s.length) }
    }
    FileView {
        path: w.folder ? w.folder + "/meta.json" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { w.meta = Object.assign({ waterline: -1, glints: [], spouts: [], bubbleZone: [0, 0.6, 1, 1], swimZone: [0, 0.7, 1, 0.93] }, JSON.parse(text())) } catch (e) {} }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: scan.running = true }
    Timer { interval: (Config.data.rotateHours || 3) * 3600 * 1000; running: w.names.length > 1; repeat: true; onTriggered: w.next() }
}
