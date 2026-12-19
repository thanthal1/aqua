pragma Singleton
import QtQuick
import Quickshell

// appId -> icon name, via the desktop entry when one matches.
Singleton {
    function entry(appId) {
        if (!appId) return null
        return DesktopEntries.heuristicLookup(appId) || DesktopEntries.byId(appId) || null
    }
    function icon(appId) {
        const e = entry(appId)
        return e && e.icon ? e.icon : (appId || "application-x-executable").toLowerCase()
    }
}
