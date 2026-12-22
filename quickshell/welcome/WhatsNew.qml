import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// "What's new": after an update, the CHANGELOG.md notes for the releases you
// hadn't seen yet, once. It goes by the release tag this copy is on (git
// describe), against settings.lastSeenVersion. A new install just notes the
// version and shows nothing (the setup welcomes you instead); an install from
// before this window existed gets its release's notes.
// Again: Settings › About, or qs -c aqua ipc call aqua whatsnew
Scope {
    id: wn
    property string tag: ""
    property string log: ""
    // the sections newer than what you'd seen ("## v0.2.0" headings), as markdown
    function notes(since) {
        const parts = log.split(/^## /m).slice(1)
        const out = []
        for (const p of parts) {
            const head = p.split("\n")[0].trim()
            if (since && head === since) break
            out.push("## " + p.trim())
        }
        return out.length ? out.join("\n\n") : parts.length ? "## " + parts[0].trim() : ""
    }
    // the heading after this release's, so notes() stops right after it
    function notesAfter(t) {
        const heads = log.split(/^## /m).slice(1).map(p => p.split("\n")[0].trim())
        const i = heads.indexOf(t)
        return i >= 0 && i + 1 < heads.length ? heads[i + 1] : ""
    }
    property string shown: ""

    Process {
        running: true
        command: ["sh", "-c", "cd \"$1\" && top=$(git rev-parse --show-toplevel) && git describe --tags --abbrev=0 2>/dev/null; echo; cat \"$top/CHANGELOG.md\" 2>/dev/null", "sh", Quickshell.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const i = text.indexOf("\n")
                wn.tag = text.slice(0, i).trim(); wn.log = text.slice(i + 1)
                if (!wn.tag || !wn.log) return
                const seen = Config.data.lastSeenVersion
                // nothing seen yet: a new install (its setup isn't done) notes the
                // version quietly; one from before this window gets this release's notes
                if (!seen && !Config.data.setupDone) { Config.set("lastSeenVersion", wn.tag); return }
                if (!seen) { wn.shown = wn.notes(wn.notesAfter(wn.tag)); if (wn.shown) Ui.whatsNew = true; return }
                if (seen !== wn.tag) { wn.shown = wn.notes(seen); Ui.whatsNew = true }
            }
        }
    }
    Connections {
        target: Ui
        function onWhatsNewChanged() { if (Ui.whatsNew && !wn.shown) wn.shown = wn.notes("") }
    }

    Loader {
        active: Ui.whatsNew && wn.shown !== ""
        sourceComponent: FloatingWindow {
            id: win
            title: "What's new in AQUA"
            visible: true
            color: "transparent"
            implicitWidth: 680; implicitHeight: 560
            minimumSize: Qt.size(520, 400)
            onClosed: win.done()
            function done() { Config.set("lastSeenVersion", wn.tag); wn.shown = ""; Ui.whatsNew = false }

            WindowGlass { anchors.fill: parent; solid: true }
            ColumnLayout {
                anchors { fill: parent; margins: 32 }
                spacing: 14
                Row {
                    spacing: 14
                    GlossOrb { width: 54; height: 54; glyph: "󰚰"; glyphSize: 26; mouseArea.enabled: false }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { text: "What's new"; display: true; size: 26; font.weight: Font.Bold }
                        Label { text: "AQUA " + wn.tag; color: Theme.textDim; size: 13 }
                    }
                }
                // the notes, on a darker card
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: Theme.r(16)
                    color: Qt.rgba(0, 0.05, 0.18, 0.38)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                    Flickable {
                        anchors { fill: parent; margins: 18 }
                        clip: true; contentHeight: body.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        Label {
                            id: body
                            width: parent.width
                            text: wn.shown; textFormat: Text.MarkdownText; wrapMode: Text.WordWrap; size: 14
                            onLinkActivated: l => Qt.openUrlExternally(l)
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    StudioButton { glyph: "󰄬"; text: "Nice"; primary: true; onClicked: { Sound.play("bubble", 0.5); win.done() } }
                }
            }
        }
    }
}
