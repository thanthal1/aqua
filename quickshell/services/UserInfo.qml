pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Display name from the passwd GECOS field (falls back to the login name),
// and the profile picture: ~/.face, the file display managers and other
// shells read too. The greeter runs as its own `greeter` user, so it sets
// `login` to the person who logs in and `faceFile` to its copy of the face.
Singleton {
    id: u
    property string login: Quickshell.env("USER") || "friend"
    onLoginChanged: { full = ""; lookup.running = true }
    property string full: ""
    readonly property string name: full || (login.charAt(0).toUpperCase() + login.slice(1))
    readonly property string first: name.split(" ")[0]
    // ── the profile picture ────────────────────────────────────────────
    property string faceFile: Quickshell.env("HOME") + "/.face"
    property bool hasFace: false
    property int faceRev: 0
    readonly property string face: hasFace ? "file://" + faceFile + "?v=" + faceRev : ""
    property bool settingFace: false
    property string faceError: ""
    signal faceUpdated()
    onFaceFileChanged: faceCheck.running = true
    Process {
        id: faceCheck
        running: true
        command: ["test", "-s", u.faceFile]
        onExited: code => u.hasFace = code === 0
    }
    // a square crop of the middle, 512 px, as PNG
    function setFace(path) {
        if (settingFace || !path) return
        settingFace = true; faceError = ""
        faceSet.command = ["sh", "-c", 'magick "$1[0]" -auto-orient -resize 512x512^ -gravity center -extent 512x512 "png:$2.tmp" && mv -f "$2.tmp" "$2"',
                           "sh", path.replace(/^file:\/\//, ""), faceFile]
        faceSet.running = true
    }
    function removeFace() { faceRemove.running = true }
    function chooseFace() { if (!facePick.running) facePick.running = true }
    Process {
        id: faceSet
        stderr: StdioCollector { id: faceErr }
        onExited: code => {
            u.settingFace = false
            if (code === 0) { u.hasFace = true; u.faceRev += 1; u.faceUpdated() }
            else u.faceError = "Couldn't use that picture: " + (faceErr.text.trim().split("\n").pop() || "it couldn't be read")
        }
    }
    Process {
        id: faceRemove
        command: ["rm", "-f", u.faceFile]
        onExited: { u.hasFace = false; u.faceRev += 1; u.faceUpdated() }
    }
    readonly property var picturePatterns: ["jpg", "jpeg", "png", "webp", "gif", "JPG", "JPEG", "PNG", "WEBP"].map(x => "*." + x)
    Process {
        id: facePick
        // the portal's chooser (scripts/pick.py), zenity if there's no portal
        command: ["sh", "-c", 'python3 "$0" "$@"; c=$?; [ $c -eq 3 ] || exit $c; exec zenity --file-selection "--title=AQUA · Choose a profile picture" "--file-filter=Pictures | ' + u.picturePatterns.join(" ") + '"',
                  Quickshell.shellDir + "/scripts/pick.py", "--title", "AQUA · Choose a profile picture", "--filter", "Pictures"].concat(u.picturePatterns)
        stdout: StdioCollector { onStreamFinished: { const f = text.trim(); if (f) u.setFace(f) } }
    }

    Process {
        id: lookup
        running: true
        command: ["getent", "passwd", u.login]
        stdout: StdioCollector { onStreamFinished: { const f = text.split(":"); if (f.length > 4) u.full = f[4].split(",")[0].trim() } }
    }
}
