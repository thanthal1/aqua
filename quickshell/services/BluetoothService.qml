pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.core

// Bluetooth for the whole shell: adapter power, scanning, device lists,
// and pairing that works with devices needing a PIN or passkey.
//
// Ported from noctalia-shell's Services/Networking/BluetoothService.qml
// (MIT, Copyright (c) 2025 noctalia-dev). Pairing goes through
// scripts/bluetooth-pair.py, which drives bluetoothctl so BlueZ has an
// agent. Unlike the original, a passkey is never confirmed automatically:
// `prompt` asks the user (Settings → Connections, or the control center).
Singleton {
    id: bt

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool blocked: adapter ? adapter.state === BluetoothAdapterState.Blocked : false
    readonly property bool scanning: adapter ? adapter.discovering : false
    readonly property bool discoverable: adapter ? adapter.discoverable : false

    readonly property var all: adapter ? adapter.devices.values : []
    readonly property var connected: all.filter(d => d.connected)
    readonly property var paired: all.filter(d => d.paired && !d.connected)
    readonly property var nearby: sortDevices(all.filter(d => !d.paired && !d.connected
        && (!Config.data.bluetooth.hideUnnamed || hasRealName(d))))

    // ── pairing state (one at a time) ───────────────────────────────────
    property var pairingDevice: null
    property string prompt: ""         // "" | "confirm" | "pin" | "display"
    property string passkey: ""        // the code to confirm or to type on the device
    property string lastResult: ""     // paired | connected | failed

    function hasRealName(d) {
        const n = d.name || d.deviceName || ""
        return n !== "" && n.replace(/[-:]/g, "").toUpperCase() !== d.address.replace(/:/g, "").toUpperCase()
    }
    // named devices first, then by signal (as noctalia does)
    function sortDevices(list) {
        return list.slice().sort((a, b) => {
            const an = hasRealName(a), bn = hasRealName(b)
            if (an !== bn) return an ? -1 : 1
            return (a.name || "").localeCompare(b.name || "")
        })
    }
    function glyph(d) {
        const i = (d && d.icon) || ""
        return i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0 ? "󰋋"
            : i.indexOf("audio") >= 0 ? "󰓃" : i.indexOf("mouse") >= 0 ? "󰍽"
            : i.indexOf("keyboard") >= 0 ? "󰌌" : i.indexOf("phone") >= 0 ? "󰏲"
            : i.indexOf("gaming") >= 0 || i.indexOf("joystick") >= 0 ? "󰊗"
            : i.indexOf("computer") >= 0 ? "󰟀" : i.indexOf("video") >= 0 || i.indexOf("display") >= 0 ? "󰍹" : "󰂯"
    }
    function busy(d) {
        return d && (d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting
                     || (pairProc.running && pairingDevice === d))
    }
    function status(d) {
        if (!d) return ""
        if (pairProc.running && pairingDevice === d) return prompt === "confirm" ? "Confirm the code" : prompt === "pin" ? "Enter the PIN" : "Pairing…"
        if (d.pairing) return "Pairing…"
        if (d.blocked) return "Blocked"
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting…"
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting…"
        if (d.connected) return d.batteryAvailable ? "Connected · 󰁹 " + Math.round(d.battery * 100) + "%" : "Connected"
        if (d.paired) return "Paired"
        return "Not paired"
    }

    // ── actions ─────────────────────────────────────────────────────────
    function setEnabled(on) { if (adapter) adapter.enabled = on }
    function setScan(on) { if (adapter && (on || adapter.discovering)) adapter.discovering = on }
    function setDiscoverable(on) { if (adapter) adapter.discoverable = on }
    function connect(d) { if (!d) return; d.trusted = true; d.connect() }
    function disconnect(d) { if (d) d.disconnect() }
    function forget(d) { if (!d) return; setAutoConnect(d, false); d.trusted = false; d.forget() }
    // the one button for a device: connect / disconnect / pair
    function activate(d) {
        if (!d || busy(d)) return
        if (d.connected) disconnect(d)
        else if (d.paired || d.trusted) connect(d)
        else pair(d)
    }

    property bool _scanWasOn: false
    function pair(d) {
        if (!d || pairProc.running) return
        pairingDevice = d; prompt = ""; passkey = ""; lastResult = ""
        _scanWasOn = scanning
        setScan(false)   // less radio churn while pairing (noctalia does the same)
        pairProc.command = ["python3", Quickshell.shellDir + "/scripts/bluetooth-pair.py", d.address, "45", "5", "2"]
        pairProc.running = true
    }
    // answers for the pairing prompts
    function confirm(yes) { if (pairProc.running) { pairProc.write((yes ? "yes" : "no") + "\n"); prompt = "" } }
    function submitPin(pin) { if (pairProc.running) { pairProc.write(pin + "\n"); prompt = "" } }
    function cancelPair() { if (pairProc.running) pairProc.running = false; prompt = "" }

    Process {
        id: pairProc
        stdinEnabled: true
        environment: ({ LC_ALL: "C" })
        stdout: SplitParser {
            onRead: line => {
                let m
                if ((m = line.match(/^PASSKEY_CONFIRM (\d+)/))) { bt.passkey = m[1]; bt.prompt = "confirm"; Sound.play("notify", 0.6) }
                else if (line.indexOf("PIN_REQUIRED") === 0) { bt.prompt = "pin"; Sound.play("notify", 0.6) }
                else if ((m = line.match(/^PASSKEY_DISPLAY (\d+)/))) { bt.passkey = m[1]; bt.prompt = "display" }
                else if ((m = line.match(/^RESULT (\w+)/))) bt.lastResult = m[1]
            }
        }
        onExited: {
            const d = bt.pairingDevice
            if (bt.lastResult === "connected") { Sound.play("unlock", 0.5); if (d) bt.setAutoConnect(d, true) }
            else if (bt.lastResult !== "paired") Sound.play("error", 0.5)
            bt.prompt = ""
            bt.pairingDevice = null
            if (bt._scanWasOn) bt.setScan(true)
        }
    }

    // ── auto-connect: remembered per device (as in noctalia) ────────────
    function autoConnect(d) { return !!(d && cache.autoConnect[d.address]) }
    function setAutoConnect(d, on) {
        if (!d) return
        const m = Object.assign({}, cache.autoConnect)
        if (on) m[d.address] = d.name || d.deviceName || ""
        else delete m[d.address]
        cache.autoConnect = m
        cacheFile.writeAdapter()
    }
    function attemptAutoConnect() {
        if (!enabled || !Config.data.bluetooth.autoConnect) return
        queue = all.filter(d => d.paired && !d.connected && !d.blocked && autoConnect(d))
        if (queue.length) stepTimer.restart()
    }
    property var queue: []
    Timer { id: stepTimer; interval: 500; onTriggered: { const d = bt.queue.shift(); if (d && !d.connected) bt.connect(d); if (bt.queue.length) restart() } }
    Timer { id: autoTimer; interval: 1500; onTriggered: bt.attemptAutoConnect() }
    Connections {
        target: bt.adapter
        function onEnabledChanged() { if (bt.adapter && bt.adapter.enabled) autoTimer.restart() }
    }
    Component.onCompleted: autoTimer.restart()

    FileView {
        id: cacheFile
        path: Config.stateDir + "/bluetooth.json"
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter { id: cache; property var autoConnect: ({}) }
    }
}
