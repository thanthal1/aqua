pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core

// AQUA's own updates (scripts/aqua-update.sh): which version this is, whether
// a newer one is out on your channel, and the update itself. Checks once a
// day (settings.updateCheck) and says so with a notification. With
// settings.autoUpdate it installs it too, once you've left the computer
// alone for a few minutes (never while something holds the screen awake).
// The shell never restarts under a locked screen: then it waits for unlock.
Singleton {
    id: u
    readonly property string script: Quickshell.shellDir + "/scripts/aqua-update.sh"
    property string channel: ""
    property string current: ""
    property string latest: ""
    property bool available: false
    property bool dirty: false
    property bool canRollback: false
    property bool checking: false
    property bool updating: false
    property string message: ""
    property string told: ""            // the version already announced
    property bool restartPending: false
    readonly property bool autoWanted: Config.data.autoUpdate && available && !dirty && !updating

    function check() { if (!checker.running) { checking = true; checker.running = true } }
    function update() { if (!updater.running) { updating = true; message = ""; updater.command = [script]; updater.running = true } }
    function rollback() { if (!updater.running) { updating = true; message = ""; updater.command = [script, "--rollback"]; updater.running = true } }
    function setChannel(c) { Quickshell.execDetached([script, "--channel", c]); chanTimer.restart() }
    Timer { id: chanTimer; interval: 400; onTriggered: u.check() }

    Process {
        id: checker
        command: [u.script, "--check"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text.trim().split("\n").pop())
                    u.channel = j.channel; u.current = j.current; u.latest = j.latest
                    u.available = j.update; u.dirty = j.dirty; u.canRollback = j.previous
                    if (u.available && u.channel === "release" && u.told !== u.latest && !Config.data.autoUpdate) {
                        u.told = u.latest
                        Quickshell.execDetached(["notify-send", "-a", "AQUA", "-i", "system-software-update",
                            "AQUA " + u.latest + " is out", "Settings › About updates it."])
                    }
                } catch (e) { u.message = "Couldn't check for updates." }
            }
        }
        onExited: u.checking = false
    }
    Process {
        id: updater
        stdout: StdioCollector { id: upOut }
        stderr: StdioCollector { id: upErr }
        // on success the shell restarts; this only lands if it didn't
        onExited: code => {
            u.updating = false
            u.restartPending = code === 0 && upOut.text.includes("restart-pending")
            u.message = (code === 0 ? upOut.text : upErr.text || upOut.text).trim().split("\n").filter(l => !l.startsWith("restart-pending")).pop() || ""
            u.check()
        }
    }
    // an update finished under the lock: restart into it once you're back
    Connections {
        target: Session
        function onLockedChanged() { if (!Session.locked && u.restartPending) restartSoon.restart() }
    }
    Timer {
        id: restartSoon; interval: 1500
        onTriggered: if (!Session.locked) Quickshell.execDetached(["setsid", "-f", "sh", "-c", "qs -c aqua kill >/dev/null 2>&1; sleep 1; qs -c aqua -d >/dev/null 2>&1"])
    }
    // auto-update: after 3 idle minutes, and not under the lock
    IdleMonitor {
        enabled: u.autoWanted
        timeout: 180
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && u.autoWanted && !Session.locked) u.update()
    }

    // a look at startup, then once a day
    Timer {
        running: Config.data.updateCheck
        interval: 24 * 3600 * 1000; repeat: true; triggeredOnStart: true
        onTriggered: startDelay.restart()
    }
    Timer { id: startDelay; interval: 60 * 1000; onTriggered: u.check() }
}
