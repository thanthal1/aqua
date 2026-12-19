pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// UTC offsets for the configured world clocks (QML's JS has no Intl time
// zones, so ask `date` once an hour and do the arithmetic ourselves).
Singleton {
    id: wt
    property var offsets: ({})     // tz -> minutes east of UTC
    function format(tz, now) {
        const off = offsets[tz]
        if (off === undefined) return "…"
        const utc = now.getTime() + now.getTimezoneOffset() * 60000
        const d = new Date(utc + off * 60000)
        return Qt.formatTime(d, Config.data.use24h ? "HH:mm" : "h:mm AP")
    }
    Process {
        id: p
        command: ["sh", "-c", "for tz in \"$@\"; do echo \"$tz $(TZ=$tz date +%z)\"; done", "sh"].concat((Config.data.worldClocks || []).map(c => c.tz))
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.trim().split("\n")) {
                    const [tz, z] = l.split(" ")
                    if (!z) continue
                    const sign = z[0] === "-" ? -1 : 1
                    o[tz] = sign * (parseInt(z.slice(1, 3)) * 60 + parseInt(z.slice(3, 5)))
                }
                wt.offsets = o
            }
        }
    }
    Timer { interval: 3600000; running: true; repeat: true; triggeredOnStart: true; onTriggered: p.running = true }
}
