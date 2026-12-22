//@ pragma UseQApplication
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_SCALE_FACTOR=1
//@ pragma Env QT_AUTO_SCREEN_SCALE_FACTOR=0
//@ pragma Env XCURSOR_THEME=Aqua
//@ pragma Env XCURSOR_SIZE=28
//@ pragma IconTheme Papirus
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import qs.core
import qs.services
import qs.lock

// The AQUA login screen: the lock screen's own face (lock/LockFace.qml),
// asking greetd instead of PAM. greetd runs it as the `greeter` user inside
// a small niri (scripts/aqua-greeter, set up by scripts/aqua-greeter-install.sh):
//
//   greetd → aqua-greeter → niri -c /etc/aqua-greeter/niri.kdl → qs -p greeter.qml
//
// It can't read your home, so your shell keeps a snapshot of your look where
// it can (scripts/aqua-greeter-sync.sh): settings, sounds, the wallpaper
// that's showing, and who logs in. The greeter's HOME points there.
//   AQUA_GREETER_DIR      the snapshot (default /var/lib/aqua-greeter/home)
//   AQUA_GREETER_MARK     a file touched just before the session starts, so the
//                         launcher knows the login worked (no fallback needed)
ShellRoot {
    id: g
    readonly property string dir: Quickshell.env("AQUA_GREETER_DIR") || Quickshell.env("HOME")
    readonly property string mark: Quickshell.env("AQUA_GREETER_MARK") || ""

    // the lock face's owner
    readonly property bool greeter: true
    readonly property string background: info.wallpaper ? g.dir + "/" + info.wallpaper : ""
    readonly property var backgroundLayout: info.layout || ({})
    property string password: ""
    property bool busy: false
    property bool failed: false
    property string message: Greetd.available ? "" : "greetd isn't running: this is only a preview"

    // who logs in, and into what (written by the sync)
    property var info: ({})
    readonly property string user: info.user || UserInfo.login
    readonly property var session: info.session && info.session.length ? info.session : ["niri-session"]
    FileView {
        path: g.dir + "/greeter.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try { g.info = JSON.parse(text()) } catch (e) { g.info = {} }
            if (g.info.user) UserInfo.login = g.info.user      // not `greeter`
            UserInfo.faceFile = g.dir + "/face.png"              // the sync's copy of ~/.face
        }
    }

    function tryUnlock() {
        if (busy || password.length === 0) return
        if (!Greetd.available) { failed = true; message = "greetd isn't running"; return }
        busy = true; failed = false; message = ""
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
        Greetd.createSession(user)
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(g.password)
            else g.message = message
        }
        function onAuthFailure(message) {
            g.busy = false; g.failed = true; g.password = ""
            g.message = "That wasn't it — try again"
            Sound.play("error")
        }
        function onReadyToLaunch() {
            g.password = ""; g.message = "Welcome back"
            Sound.play("unlock")
            // mark it first: the launcher mustn't fall back once a session is on its way
            if (g.mark) marker.running = true
            else launchSoon.restart()
        }
        function onError(error) {
            g.busy = false; g.failed = true; g.password = ""
            g.message = error
            Sound.play("error")
        }
    }
    Process { id: marker; command: ["touch", g.mark]; onExited: launchSoon.restart() }
    // a beat for the welcome, then greetd starts the session and this quits
    Timer { id: launchSoon; interval: 450; onTriggered: Greetd.launch(g.session, [], true) }

    // tests only (AQUA_GREETER_TEST=1, never set by the launcher): type and press Enter
    IpcHandler {
        target: "greeter"
        enabled: Quickshell.env("AQUA_GREETER_TEST") === "1"
        function enter(password: string): string { g.password = password; g.tryUnlock(); return Greetd.state.toString() }
        function status(): string { return JSON.stringify({ user: g.user, busy: g.busy, failed: g.failed, message: g.message, available: Greetd.available }) }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aqua-greeter"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#04263F"
            LockFace { anchors.fill: parent; owner: g }
        }
    }
}
