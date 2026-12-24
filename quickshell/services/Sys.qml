pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU / RAM / temperature sampling for the system gadgets.
Singleton {
    id: s
    property real cpu: 0
    property real mem: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real temp: 0
    property var cpuHistory: []
    property var prev: null
    property real uptimeH: 0

    // read in this process: starting programs every two seconds cost more
    // than everything else the idle shell did
    component Reader: FileView { printErrors: false; blockLoading: true }
    Reader { id: statFile; path: "/proc/stat" }
    Reader { id: memFile; path: "/proc/meminfo" }
    Reader { id: upFile; path: "/proc/uptime" }
    property var zones: []
    Variants { id: temps; model: s.zones; Reader { required property string modelData; path: modelData } }
    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/thermal/thermal_zone*/temp 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: s.zones = text.split("\n").filter(l => l) }
    }
    function sample() {
        for (const f of [statFile, memFile, upFile]) f.reload()
        const c = statFile.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        if (c.length > 4) {
            const idle = c[3] + c[4], total = c.reduce((a, b) => a + b, 0)
            if (s.prev) {
                const dt = total - s.prev.total, di = idle - s.prev.idle
                s.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0
                const h = s.cpuHistory.slice(-39); h.push(s.cpu); s.cpuHistory = h
            }
            s.prev = { total: total, idle: idle }
        }
        const m = memFile.text(), kb = k => { const r = m.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")); return r ? Number(r[1]) : 0 }
        const mt = kb("MemTotal"), ma = kb("MemAvailable")
        if (mt > 0) { s.memTotalGb = mt / 1048576; s.memUsedGb = (mt - ma) / 1048576; s.mem = (mt - ma) / mt }
        s.uptimeH = (parseFloat(upFile.text()) || 0) / 3600
        let hot = 0
        for (const z of temps.instances) { z.reload(); hot = Math.max(hot, parseInt(z.text()) || 0) }
        if (hot > 0) s.temp = hot / 1000
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.sample() }
}
