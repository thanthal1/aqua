pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Display name from the passwd GECOS field (falls back to the login name).
// The greeter runs as its own `greeter` user, so it sets `login` to the
// person who logs in.
Singleton {
    id: u
    property string login: Quickshell.env("USER") || "friend"
    onLoginChanged: { full = ""; lookup.running = true }
    property string full: ""
    readonly property string name: full || (login.charAt(0).toUpperCase() + login.slice(1))
    readonly property string first: name.split(" ")[0]
    Process {
        id: lookup
        running: true
        command: ["getent", "passwd", u.login]
        stdout: StdioCollector { onStreamFinished: { const f = text.split(":"); if (f.length > 4) u.full = f[4].split(",")[0].trim() } }
    }
}
