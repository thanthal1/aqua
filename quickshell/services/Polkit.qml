pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// AQUA's polkit agent: when an app asks for administrator rights (pkexec,
// a settings panel, a package manager), the request comes here and the
// glass password sheet (control/AuthDialog.qml) asks for it.
// If another agent is already registered this one stays quiet.
Singleton {
    id: p
    readonly property bool registered: agent.isRegistered
    readonly property bool active: agent.isActive && agent.flow !== null
    readonly property var flow: agent.flow
    function who(identity) {
        if (!identity) return ""
        return identity.displayName || identity.name || String(identity)
    }
    function submit(text) { if (flow && flow.isResponseRequired) flow.submit(text) }
    function cancel() { if (flow) flow.cancelAuthenticationRequest() }

    PolkitAgent { id: agent }
}
