pragma Singleton
import QtQuick
import Quickshell

// One beat for everything that moves by itself. Any change in a layer makes
// niri draw a new frame of the whole screen, so ten things each on a clock of
// their own cost ten times as many frames as ten things moving together. A
// QML animation is worse: while one runs, its window redraws at the screen's
// full rate. So whatever loops for ever joins this instead, through OnBeat
// (a step) or Loop (a phase); animations are for what ends.
//
// Thirty beats a second, for those who need them: with nobody listening, or
// nobody to see it, there are none.
Singleton {
    id: b
    readonly property int length: 33        // ms
    property var members: []
    property int stride: 1                  // beats at a time: the busiest member's
    property int n: 0
    function join(m) { if (!members.includes(m)) { members = members.concat([m]); refresh() } }
    function leave(m) { if (members.includes(m)) { members = members.filter(x => x !== m); refresh() } }
    function refresh() { if (members.length) stride = Math.max(1, Math.min(...members.map(m => m.every))) }
    Timer {
        interval: b.length * b.stride
        running: b.members.length > 0 && !Session.locked && !Ui.fullscreen
        repeat: true
        onRunningChanged: { for (const m of b.members) m.last = 0 }
        onTriggered: {
            b.n = (Math.floor(b.n / b.stride) + 1) * b.stride % 3600000
            const now = Date.now()
            for (const m of b.members) if (m && b.n % m.every === 0) {
                const dt = m.last ? Math.min(0.1 * m.every, (now - m.last) / 1000) : b.length * m.every / 1000
                m.last = now
                m.stepped(dt)
            }
        }
    }
}
