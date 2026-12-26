import QtQuick

// A movement that repeats for ever, on the shared beat: `at` runs from 0 to 1
// in `period` ms and starts over; `wave` swings 0 → 1 → 0 in that time.
QtObject {
    id: l
    property bool on: true
    property real period: 3000
    property int every: Theme.perf === "max" ? 1 : 2
    property real at: 0
    readonly property real wave: 0.5 - 0.5 * Math.cos(at * 2 * Math.PI)
    property OnBeat beat: OnBeat { on: l.on; every: l.every; onStepped: dt => l.at = (l.at + dt * 1000 / l.period) % 1 }
}
