pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Caps Lock and Num Lock, from the keyboards' LEDs
// (/sys/class/leds/<input>::capslock/brightness, readable by every user, so
// the login screen can use it too). Any keyboard with it on counts.
// Read four times a second (tiny in-process reads).
Singleton {
    id: k
    property bool caps: false
    property bool num: false
    property var capsFiles: []
    property var numFiles: []
    property bool watching: true

    Process {
        running: true
        command: ["sh", "-c", "for f in /sys/class/leds/*::capslock /sys/class/leds/*::numlock; do [ -e \"$f/brightness\" ] && echo \"$f/brightness\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.split("\n").filter(l => l)
                k.capsFiles = all.filter(l => l.includes("::capslock"))
                k.numFiles = all.filter(l => l.includes("::numlock"))
            }
        }
    }
    // one reader per LED file: in-process reads, no programs started
    Variants {
        id: views
        model: k.capsFiles.concat(k.numFiles)
        FileView {
            required property string modelData
            readonly property bool isCaps: modelData.includes("::capslock")
            path: modelData
            printErrors: false
            onLoaded: k.sum()
        }
    }
    function sum() {
        let c = false, n = false
        for (const v of views.instances) {
            const on = (v.text() || "0").trim() !== "0"
            if (v.isCaps) c = c || on; else n = n || on
        }
        caps = c; num = n
    }
    Timer {
        interval: 250; repeat: true
        running: k.watching && views.instances.length > 0
        onTriggered: { for (const v of views.instances) v.reload() }
    }
}
