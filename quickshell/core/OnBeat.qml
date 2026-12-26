import QtQuick

// Steps with the shared beat (Beat.qml) while `on`: every beat, or every
// second, third… one. `dt` is the seconds since its last step.
QtObject {
    id: o
    property bool on: false
    property int every: 1
    property real last: 0
    signal stepped(real dt)
    function sync() { last = 0; if (on) Beat.join(o); else Beat.leave(o) }
    onOnChanged: sync()
    onEveryChanged: Beat.refresh()
    Component.onCompleted: sync()
    Component.onDestruction: Beat.leave(o)
}
