pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Display name from the passwd GECOS field (falls back to the login name).
Singleton {
    id: u
    readonly property string login: Quickshell.env("USER") || "friend"
    property string full: ""
    readonly property string name: full || (login.charAt(0).toUpperCase() + login.slice(1))
    readonly property string first: name.split(" ")[0]
    Process {
        running: true
        command: ["getent", "passwd", u.login]
        stdout: StdioCollector { onStreamFinished: { const f = text.split(":"); if (f.length > 4) u.full = f[4].split(",")[0].trim() } }
    }
}
