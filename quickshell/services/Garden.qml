pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The desktop garden. The plant grows with the minutes you spend at the
// desk (Stats.minutesActive), needs watering about once a day, perks up in
// daylight and droops a little at night.
Singleton {
    id: g
    property alias wateredAt: a.wateredAt
    property alias planted: a.planted
    property real now: Date.now()
    readonly property real thirst: Math.min(1, (now - a.wateredAt) / (26 * 3600 * 1000))
    readonly property real growth: Math.min(1, Stats.minutesActive / (60 * 40))   // fully grown after ~40h at the desk
    readonly property int leaves: 2 + Math.floor(growth * 12)
    readonly property bool flowering: growth > 0.6 && thirst < 0.7
    readonly property real health: Math.max(0.2, 1 - Math.max(0, thirst - 0.5) * 1.6)
    readonly property string status: thirst > 0.85 ? "Thirsty!" : thirst > 0.5 ? "Could use water" : flowering ? "Blooming" : "Growing"
    function water() { a.wateredAt = Date.now(); now = Date.now(); Sound.play("drop") }

    FileView {
        path: Config.stateDir + "/garden.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) { a.wateredAt = Date.now(); a.planted = Date.now(); writeAdapter() } }
        JsonAdapter { id: a; property real wateredAt: 0; property real planted: 0 }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: g.now = Date.now() }
}
