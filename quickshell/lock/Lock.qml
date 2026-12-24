import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// The AQUA lock screen. A real ext-session-lock-v1 lock (the compositor
// keeps everything hidden until PAM says yes) — the visuals are only paint
// on the lock surfaces, never an overlay pretending to be a lock.
//   - blurred live wallpaper with drifting bubbles
//   - huge translucent clock, date, weather
//   - frosted password capsule with a glowing aqua ring (pulses while
//     checking, flashes coral and shakes on a wrong password)
//   - battery bubble, now playing
// IPC:  qs -c aqua ipc call lock lock
// Idle: locks after settings.lockAfterMinutes
Scope {
    id: root

    property string password: ""
    property bool busy: false
    property bool failed: false
    property string message: ""

    function tryUnlock() {
        if (busy || password.length === 0) return
        busy = true; failed = false; message = ""
        pam.start()
    }

    PamContext {
        id: pam
        config: Quickshell.env("AQUA_PAM_SERVICE") || "login"
        user: UserInfo.login
        onPamMessage: {
            if (responseRequired) respond(root.password)
            else if (messageIsError) root.message = message
        }
        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                root.password = ""
                Sound.play("unlock")
                // the preview tests the same check without locking: say it worked
                if (root.preview && !Session.locked) {
                    root.message = "Your password works: the lock screen will open with it."
                    previewDone.restart()
                }
                Session.locked = false
            } else {
                root.failed = true
                root.password = ""
                root.message = "That wasn't it — try again"
                Sound.play("error")
            }
        }
        onError: err => { root.busy = false; root.failed = true; root.message = "Authentication error"; Sound.play("error") }
    }

    WlSessionLock {
        id: lock
        locked: Session.locked
        onLockedChanged: if (locked) { Sound.play("lock"); root.password = ""; root.failed = false; root.message = "" }

        WlSessionLockSurface {
            id: surface
            color: "#04263F"

            LockFace { anchors.fill: parent; owner: root }
        }
    }

    // ── preview: same face in a normal overlay; Esc closes it. Typing your
    // password in it runs the real check (PAM), so it's how to test the
    // unlock without locking anything ──
    property bool preview: false
    onPreviewChanged: { password = ""; failed = false; message = preview ? "Type your password to test it. Nothing is locked." : "" }
    Timer { id: previewDone; interval: 2600; onTriggered: root.preview = false }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.preview && !Session.locked
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aqua-lock-preview"
            WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#04263F"
            // only while it's open: hidden, its bubbles would still animate
            Loader { anchors.fill: parent; active: root.preview && !Session.locked; focus: true; sourceComponent: LockFace { owner: root } }
            Text { anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 14 } text: "PREVIEW: not locked · type your password to test it · Esc closes"; color: "white"; opacity: 0.7; font.pixelSize: 13 }
            Item { focus: true; Keys.onEscapePressed: root.preview = false }
            Timer { running: root.preview; interval: 60000; onTriggered: root.preview = false }
        }
    }

    // the login screen (greeter.qml) can't read your home: keep its copy of
    // your look current (does nothing unless it's installed)
    readonly property string shownWallpaper: Wallpapers.still(Daylight.shownPhase)     // a frame, if it moves
    readonly property string shownLayout: JSON.stringify(Wallpapers.layout)
    onShownWallpaperChanged: greeterSync.restart()
    onShownLayoutChanged: greeterSync.restart()
    Connections { target: UserInfo; function onFaceUpdated() { greeterSync.restart() } }
    Timer {
        id: greeterSync
        interval: 5000; running: true
        onTriggered: Quickshell.execDetached([Quickshell.shellDir + "/scripts/aqua-greeter-sync.sh", root.shownWallpaper, root.shownLayout])
    }
    FileView {
        path: Config.dir + "/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: greeterSync.restart()
    }

    readonly property alias ipc: lockIpc
    IpcHandler {
        id: lockIpc
        target: "lock"
        function lock(): void { Session.lock() }
        function isLocked(): bool { return Session.locked }
        function preview(): void { root.preview = !root.preview }
        function syncGreeter(): void { greeterSync.restart() }
    }

    IdleMonitor {
        timeout: Math.max(1, Config.data.lockAfterMinutes) * 60
        enabled: Config.data.lockAfterMinutes > 0
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Session.lock()
    }
    // screens off after a while (any input turns them back on: niri does that)
    IdleMonitor {
        timeout: Math.max(1, Config.data.screenOffMinutes) * 60
        enabled: Config.data.screenOffMinutes > 0
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["niri", "msg", "action", "power-off-monitors"])
    }
    // and to sleep after longer (locked first)
    IdleMonitor {
        timeout: Math.max(1, Config.data.suspendMinutes) * 60
        enabled: Config.data.suspendMinutes > 0
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) Session.suspend()
    }
}
