pragma Singleton
import QtQuick
import Quickshell

// Session actions shared by the launcher, control center, power menu and
// lock screen.
//
// Restart, shut down and log out go through ask(): the power menu opens and
// counts down (settings.sessionCountdown seconds, 0 = at once), so a stray
// click can be cancelled. Lock and sleep happen straight away.
Singleton {
    id: s
    property bool locked: false
    // keep awake: no lock, screen-off or sleep for being idle (the bar holds an idle inhibitor)
    property bool keepAwake: false
    function lock() { locked = true }
    function logout() { Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]) }
    function suspend() { lock(); Quickshell.execDetached(["sh", "-c", "sleep 1; systemctl suspend"]) }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]) }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]) }

    // ── the power menu and its countdown ────────────────────────────────
    property bool menu: false
    property string pending: ""     // "reboot" | "poweroff" | "logout" while counting down
    property int left: 0
    readonly property var names: ({ reboot: "Restarting", poweroff: "Shutting down", logout: "Logging out" })
    function run(action) {
        if (action === "lock") lock()
        else if (action === "suspend") suspend()
        else if (action === "logout") logout()
        else if (action === "reboot") reboot()
        else if (action === "poweroff") poweroff()
    }
    // lock and sleep now; the rest after the countdown
    function ask(action) {
        const wait = Math.max(0, Config.data.sessionCountdown)
        if (action === "lock" || action === "suspend" || wait === 0) { cancel(); menu = false; run(action); return }
        pending = action; left = wait; menu = true
        tick.restart()
    }
    function now() { if (!pending) return; const a = pending; cancel(); menu = false; run(a) }
    function cancel() { tick.stop(); pending = ""; left = 0 }
    function close() { cancel(); menu = false }
    Timer {
        id: tick
        interval: 1000; repeat: true
        onTriggered: { s.left -= 1; if (s.left <= 0) s.now() }
    }
}
