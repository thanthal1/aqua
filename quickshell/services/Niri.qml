pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// niri's windows and workspaces, from `niri msg --json event-stream`.
//
// AQUA used to take these from Quickshell.Niri, a module only the archived
// noctalia-qs fork has. This gives the same names (Niri.windows.values,
// Niri.workspaces.values, Niri.focusedWindow, Niri.dispatch), so AQUA runs
// on upstream Quickshell from Arch's own repos, and on the fork too.
//
// Each window and workspace is one live object, updated in place, so a
// focus change doesn't rebuild every delegate showing them.
Singleton {
    id: n
    readonly property bool available: Quickshell.env("NIRI_SOCKET") !== ""

    // { values: [...] }, the shape Quickshell.Niri had
    property var windows: ({ values: [] })
    property var workspaces: ({ values: [] })
    readonly property var focusedWindow: windows.values.find(w => w.focused) ?? null
    readonly property var focusedWorkspace: workspaces.values.find(w => w.focused) ?? null

    // run a niri action: Niri.dispatch(["focus-window", "--id", "3"])
    function dispatch(args) { Quickshell.execDetached(["niri", "msg", "action"].concat(args)) }

    component Win: QtObject {
        property int id: 0
        property string title: ""
        property string appId: ""
        property int pid: 0
        property int workspaceId: -1
        property bool focused: false
        property bool isFloating: false
        property bool urgent: false
    }
    component Ws: QtObject {
        property int id: 0
        property int idx: 0
        property string name: ""
        property string output: ""
        property bool active: false
        property bool focused: false
        property bool urgent: false
        property int activeWindowId: 0
    }
    Component { id: winC; Win {} }
    Component { id: wsC; Ws {} }

    property var _win: ({})       // id -> Win
    property var _ws: ({})        // id -> Ws

    function _fillWin(o, j) {
        o.id = j.id; o.title = j.title || ""; o.appId = j.app_id || ""; o.pid = j.pid || 0
        o.workspaceId = j.workspace_id ?? -1; o.focused = !!j.is_focused
        o.isFloating = !!j.is_floating; o.urgent = !!j.is_urgent
    }
    function _fillWs(o, j) {
        o.id = j.id; o.idx = j.idx; o.name = j.name || ""; o.output = j.output || ""
        o.active = !!j.is_active; o.focused = !!j.is_focused; o.urgent = !!j.is_urgent
        o.activeWindowId = j.active_window_id ?? 0
    }
    // replace a whole set, reusing the objects that are still there
    function _sync(map, list, comp, fill) {
        const next = {}, out = []
        for (const j of list) {
            const o = map[j.id] ?? comp.createObject(n)
            fill(o, j); next[j.id] = o; out.push(o)
        }
        for (const id in map) if (!(id in next)) map[id].destroy(1000)
        return [next, out]
    }
    function _winList() { windows = { values: Object.values(_win).sort((a, b) => a.id - b.id) } }

    function handle(ev) {
        if (ev.WindowsChanged) {
            const r = _sync(_win, ev.WindowsChanged.windows, winC, _fillWin); _win = r[0]; _winList()
        } else if (ev.WindowOpenedOrChanged) {
            const j = ev.WindowOpenedOrChanged.window
            const isNew = !(j.id in _win)
            const o = _win[j.id] ?? winC.createObject(n)
            _fillWin(o, j)
            if (o.focused) for (const id in _win) if (_win[id] !== o) _win[id].focused = false
            if (isNew) { _win[j.id] = o; _winList() }
        } else if (ev.WindowClosed) {
            const o = _win[ev.WindowClosed.id]
            if (o) { delete _win[ev.WindowClosed.id]; _winList(); o.destroy(1000) }
        } else if (ev.WindowFocusChanged) {
            const id = ev.WindowFocusChanged.id
            for (const k in _win) _win[k].focused = _win[k].id === id
        } else if (ev.WindowUrgencyChanged) {
            const o = _win[ev.WindowUrgencyChanged.id]; if (o) o.urgent = ev.WindowUrgencyChanged.urgent
        } else if (ev.WorkspacesChanged) {
            const r = _sync(_ws, ev.WorkspacesChanged.workspaces, wsC, _fillWs)
            _ws = r[0]; workspaces = { values: r[1] }
        } else if (ev.WorkspaceActivated) {
            const a = _ws[ev.WorkspaceActivated.id]
            if (!a) return
            for (const k in _ws) {
                const w = _ws[k]
                if (w.output === a.output) w.active = w === a
                if (ev.WorkspaceActivated.focused) w.focused = w === a
            }
        } else if (ev.WorkspaceActiveWindowChanged) {
            const w = _ws[ev.WorkspaceActiveWindowChanged.workspace_id]
            if (w) w.activeWindowId = ev.WorkspaceActiveWindowChanged.active_window_id ?? 0
        } else if (ev.WorkspaceUrgencyChanged) {
            const w = _ws[ev.WorkspaceUrgencyChanged.id]; if (w) w.urgent = ev.WorkspaceUrgencyChanged.urgent
        }
    }

    Process {
        id: stream
        running: n.available
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                if (!line || line[0] !== "{") return
                try { n.handle(JSON.parse(line)) } catch (e) { console.warn("niri: " + e) }
            }
        }
        // niri restarted, or the stream dropped: come back
        onRunningChanged: if (!running && n.available) again.restart()
    }
    Timer { id: again; interval: 2000; onTriggered: stream.running = n.available }
}
