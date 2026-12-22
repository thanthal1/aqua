pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// "Colours from the wallpaper" (settings.wallpaperColours): the colours of
// the wallpaper showing on the main screen (scripts/aqua-wallcolours.py),
// saved as settings.wallColours { accent, accent2, hue }. Theme shifts the
// style's blues to that hue and takes the accents from it; the Aqua look in
// apps follows too (aqua-look.py's "wallpaper" palette). Its day picture,
// so the colours don't drift with the time of day.
Singleton {
    id: c
    readonly property bool on: Config.data.wallpaperColours
    readonly property string image: on ? Wallpapers.still("day").replace(/^file:\/\//, "").replace(/\?.*$/, "") : ""
    onImageChanged: if (image) again.restart()
    Timer { id: again; interval: 300; onTriggered: { if (pick.running) again.restart(); else pick.running = true } }
    Process {
        id: pick
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/aqua-wallcolours.py", c.image]
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text) } catch (e) { return }
                const now = Config.data.wallColours || {}
                if (r.none) { if (now.accent) Config.set("wallColours", {}); return }
                if (now.accent !== r.accent || now.accent2 !== r.accent2) Config.set("wallColours", r)
            }
        }
    }
}
