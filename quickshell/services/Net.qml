pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// NetworkManager state via nmcli, plus throughput from /proc/net/dev for
// the speedometer and network gadgets.
Singleton {
    id: n
    property bool wifiEnabled: true
    property bool connected: false
    property string ssid: ""
    property int signal: 0
    property string kind: "none"     // wifi | ethernet | none
    property var networks: []        // [{ssid, signal, secure, active}]
    property real rxRate: 0          // bytes/s
    property real txRate: 0
    property var rxHistory: []
    property real lastRx: -1
    property real lastTx: -1
    readonly property string glyph: kind === "ethernet" ? "󰈀" : !wifiEnabled ? "󰖪" : !connected ? "󰤯"
        : signal > 75 ? "󰤨" : signal > 50 ? "󰤥" : signal > 25 ? "󰤢" : "󰤟"

    function human(bps) {
        if (bps > 1048576) return (bps / 1048576).toFixed(1) + " MB/s"
        if (bps > 1024) return (bps / 1024).toFixed(0) + " KB/s"
        return Math.round(bps) + " B/s"
    }
    function setWifi(on) { Quickshell.execDetached(["nmcli", "radio", "wifi", on ? "on" : "off"]); wifiEnabled = on; refreshSoon.restart() }
    // known = saved Wi-Fi connections; connect() joins one (password needed for new secured networks)
    property var known: []
    property string connecting: ""
    property string error: ""
    // A password never goes on a command line (any user can read those in
    // ps): it's written to the helper's stdin, and from there to nmcli as a
    // passwd-file. A failed first join removes the half-made profile.
    function connect(ssid, password, security) {
        if (conn.running) return
        error = ""; connecting = ssid
        if (known.indexOf(ssid) >= 0 && !password) {
            conn.command = ["nmcli", "-w", "30", "connection", "up", "id", ssid]
            conn.running = true
        } else if (!password) {
            conn.command = ["nmcli", "-w", "30", "dev", "wifi", "connect", ssid]
            conn.running = true
        } else {
            const mgmt = /WPA3/.test(security || "") && !/WPA2|WPA1/.test(security || "") ? "sae" : "wpa-psk"
            conn.command = ["sh", "-c", 'ssid="$1"; IFS= read -r pw; '
                + 'nmcli connection delete id "$ssid" >/dev/null 2>&1; '
                + 'nmcli connection add type wifi ifname "*" con-name "$ssid" ssid "$ssid" wifi-sec.key-mgmt "$2" >/dev/null || exit 1; '
                + 'printf "802-11-wireless-security.psk:%s\\n" "$pw" | nmcli -w 30 connection up id "$ssid" passwd-file /dev/stdin '
                + '|| { nmcli connection delete id "$ssid" >/dev/null 2>&1; exit 1; }', "sh", ssid, mgmt]
            conn.pending = password
            conn.running = true
        }
    }
    function disconnect() {
        Quickshell.execDetached(["sh", "-c", "nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\"{print $1}' | xargs -r -n1 nmcli dev disconnect"])
        refreshSoon.restart()
    }
    function forget(ssid) { Quickshell.execDetached(["nmcli", "connection", "delete", "id", ssid]); knownSoon.restart() }
    function scan() { if (!list.running) list.running = true }
    readonly property bool scanning: list.running

    Process {
        id: status
        command: ["sh", "-c", "nmcli -t -f WIFI radio; nmcli -t -f TYPE,STATE,CONNECTION dev; nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi list --rescan no | grep '^yes' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                n.wifiEnabled = lines[0] === "enabled"
                let k = "none", name = "", sig = 0
                for (const l of lines.slice(1)) {
                    const f = l.split(":")
                    if (f[0] === "ethernet" && f[1] === "connected") { k = "ethernet"; name = f[2] }
                    if (f[0] === "wifi" && f[1] === "connected" && k === "none") { k = "wifi"; name = f[2] }
                    if (f[0] === "yes") sig = parseInt(f[2]) || 0
                }
                n.kind = k; n.connected = k !== "none"; n.ssid = name; n.signal = sig
            }
        }
    }
    Process {
        id: list
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}
                n.networks = text.trim().split("\n").map(l => {
                    const f = l.split(":")
                    return { active: f[0] === "*", ssid: f[1], signal: parseInt(f[2]) || 0, secure: (f[3] || "").length > 0 && f[3] !== "--", security: f[3] || "" }
                }).filter(x => x.ssid && !seen[x.ssid] && (seen[x.ssid] = true)).slice(0, 12)
            }
        }
    }
    Process {
        id: conn
        property string pending: ""
        stdinEnabled: true
        onStarted: if (pending) { write(pending + "\n"); pending = "" }
        stderr: StdioCollector { id: connErr }
        onExited: code => {
            if (code !== 0) {
                n.error = (connErr.text.trim().split("\n").pop() || "Couldn't connect").replace(/^Error: /, "")
                // trying a network drops the current one first: on failure, go
                // back to whatever saved network NetworkManager picks
                Quickshell.execDetached(["sh", "-c", "d=$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\"{print $1; exit}'); [ -n \"$d\" ] && nmcli -w 30 device connect \"$d\""])
            }
            n.connecting = ""
            refreshSoon.restart(); knownSoon.restart(); n.scan()
        }
    }
    Process {
        id: knownProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: n.known = text.trim().split("\n").filter(l => /:802-11-wireless$/.test(l)).map(l => l.replace(/:802-11-wireless$/, "").replace(/\\:/g, ":"))
        }
    }
    Timer { id: knownSoon; interval: 800; running: true; onTriggered: knownProc.running = true }
    FileView { id: dev; path: "/proc/net/dev"; printErrors: false; blockLoading: true }
    function sample() {
        dev.reload()
        let rx = 0, tx = 0
        for (const l of dev.text().split("\n").slice(2)) {
            const m = l.trim().split(/[:\s]+/)
            if (m.length < 10 || m[0] === "lo") continue
            rx += parseFloat(m[1]); tx += parseFloat(m[9])
        }
        if (n.lastRx >= 0) {
            n.rxRate = Math.max(0, rx - n.lastRx) / 2
            n.txRate = Math.max(0, tx - n.lastTx) / 2
            const h = n.rxHistory.slice(-39); h.push(n.rxRate + n.txRate); n.rxHistory = h
        }
        n.lastRx = rx; n.lastTx = tx
    }
    // NetworkManager says when something changes; the slow timer is for the
    // signal strength, and in case the monitor isn't there
    Process {
        id: monitor
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: monitorSoon.restart() }
        onRunningChanged: if (!running) monitorAgain.restart()
    }
    Timer { id: monitorAgain; interval: 10000; onTriggered: monitor.running = true }
    Timer { id: monitorSoon; interval: 300; onTriggered: status.running = true }
    Timer { interval: 20000; running: true; repeat: true; triggeredOnStart: true; onTriggered: status.running = true }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: n.sample() }
    Timer { id: refreshSoon; interval: 1500; onTriggered: status.running = true }
}
