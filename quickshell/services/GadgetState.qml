pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Where each gadget sits on the desktop (dragged positions persist).
Singleton {
    id: s
    property alias positions: a.positions
    function pos(name) { const p = a.positions[name]; return p ? Qt.point(p[0], p[1]) : null }
    function save(name, x, y) {
        const p = Object.assign({}, a.positions); p[name] = [Math.round(x), Math.round(y)]; a.positions = p
    }
    function reset() { a.positions = ({}) }
    FileView {
        path: Config.stateDir + "/gadgets.json"
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter { id: a; property var positions: ({}) }
    }
}
