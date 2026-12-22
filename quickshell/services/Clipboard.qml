pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Clipboard history for the launcher (";" in the launcher): the last 50
// pieces of text you copied, newest first.
//  · in memory only: nothing is written to disk, and it's gone on logout
//  · skips what password managers mark as secret
//    (x-kde-passwordManagerHint), and anything over 64 KB
//  · settings.clipboardHistory = false turns it off and forgets it
Singleton {
    id: c
    property var items: []      // [{ text, at }]
    readonly property int max: 50
    readonly property bool on: Config.data.clipboardHistory

    onOnChanged: if (!on) items = []

    Process {
        id: watch
        running: c.on
        // each copy ends with an ASCII record separator (so newlines survive);
        // secrets and non-text are skipped
        command: ["wl-paste", "--type", "text", "--watch", "sh", "-c",
                  'wl-paste --list-types 2>/dev/null | grep -q "x-kde-passwordManagerHint" && exit 0; '
                + 'head -c 65537; printf "\\036"']
        stdout: SplitParser {
            splitMarker: "\x1e"
            onRead: t => {
                if (!t || !t.trim() || t.length > 65536) return
                const l = c.items.filter(i => i.text !== t)
                l.unshift({ text: t, at: Date.now() })
                c.items = l.slice(0, c.max)
            }
        }
        // wl-paste exits if the compositor restarts; come back
        onRunningChanged: if (!running && c.on) again.restart()
    }
    Timer { id: again; interval: 3000; onTriggered: watch.running = c.on }

    function copy(text) {
        Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy', "sh", text])
    }
    function remove(text) { items = items.filter(i => i.text !== text) }
    function clear() { items = [] }
    function search(q) {
        q = q.trim().toLowerCase()
        return q ? items.filter(i => i.text.toLowerCase().includes(q)) : items
    }
}
