pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight via brightnessctl (works without root on systemd-logind seats).
Singleton {
    id: b
    property real value: 0.5
    property int max: 1
    property bool available: false
    signal changed()

    function set(v) {
        v = Math.max(0.01, Math.min(1, v))
        value = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"])
        changed()
    }
    function refresh() { if (!probe.running) probe.running = true }

    Process {
        id: probe
        command: ["brightnessctl", "-m", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent,max
                const f = text.trim().split(",")
                if (f.length >= 5 && f[1] === "backlight") {
                    const nv = parseInt(f[2]) / parseInt(f[4])
                    b.available = true
                    if (Math.abs(nv - b.value) > 0.005) { b.value = nv; b.changed() }
                }
            }
        }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: b.refresh() }
}
