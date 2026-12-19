pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Persistent little counters that the "completely unnecessary" gadgets feed
// on: bubbles popped, apps launched, minutes at the desk. Survives reboots.
Singleton {
    id: st
    property alias bubblesPopped: a.bubblesPopped
    property alias launches: a.launches
    property alias minutesActive: a.minutesActive
    property alias notificationsSeen: a.notificationsSeen
    property alias firstRun: a.firstRun
    property int sessionMinutes: 0

    FileView {
        id: f
        path: Config.stateDir + "/stats.json"
        onAdapterUpdated: saveSoon.restart()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) { a.firstRun = Date.now(); writeAdapter() } }
        JsonAdapter {
            id: a
            property int bubblesPopped: 0
            property int launches: 0
            property int minutesActive: 0
            property int notificationsSeen: 0
            property real firstRun: 0
        }
    }
    Timer { id: saveSoon; interval: 4000; onTriggered: f.writeAdapter() }
    Timer {
        interval: 60000; running: true; repeat: true
        onTriggered: { a.minutesActive += 1; st.sessionMinutes += 1 }
    }
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Config.stateDir])
}
