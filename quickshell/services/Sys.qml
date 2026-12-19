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

    Process {
        id: p
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1; cut -d' ' -f1 /proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")
                const c = l[0].split(/\s+/).slice(1).map(Number)
                const idle = c[3] + c[4], total = c.reduce((a, b) => a + b, 0)
                if (s.prev) {
                    const dt = total - s.prev.total, di = idle - s.prev.idle
                    s.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0
                    const h = s.cpuHistory.slice(-39); h.push(s.cpu); s.cpuHistory = h
                }
                s.prev = { total: total, idle: idle }
                const mt = parseInt(l[1].split(/\s+/)[1]), ma = parseInt(l[2].split(/\s+/)[1])
                s.memTotalGb = mt / 1048576; s.memUsedGb = (mt - ma) / 1048576
                s.mem = (mt - ma) / mt
                if (l[3] && !isNaN(parseInt(l[3]))) s.temp = parseInt(l[3]) / 1000
                if (l[4]) s.uptimeH = parseFloat(l[4]) / 3600
            }
        }
    }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: p.running = true }
}
