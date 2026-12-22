pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Which screen gets what, when there's more than one.
//   main      settings.mainScreen if it's connected, else the first. The
//             desktop pets, the Studio's new gadgets by default, and the
//             wallpaper the lock and login screens show belong to it.
//   focused   the screen of niri's focused workspace.
//   popup     where the control center, calendar, power menu and password
//             sheet open: the screen whose bar was clicked, else the focused one.
// Per screen (settings.screenPrefs[name]): bar, dock (on/off) and wallpaper.
Singleton {
    id: s
    readonly property var list: Quickshell.screens
    readonly property bool many: list.length > 1
    readonly property var prefs: Config.data.screenPrefs || ({})

    function byName(n) { return n ? (list.find(x => x.name === n) ?? null) : null }
    function label(x) { return x ? x.name + (x.model ? " · " + x.model : "") : "" }

    readonly property var main: byName(Config.data.mainScreen) ?? list[0] ?? null
    readonly property string mainName: main ? main.name : ""
    readonly property var focused: byName(Niri.focusedWorkspace ? Niri.focusedWorkspace.output : "") ?? main
    readonly property var popup: byName(Ui.popupName) ?? focused
    // nothing open any more: the next popup follows the focus again
    readonly property bool anyPopup: Ui.control || Ui.calendar || Session.menu
    onAnyPopupChanged: if (!anyPopup) Ui.popupName = ""

    function pref(name, key, dflt) { const p = prefs[name]; return p && p[key] !== undefined ? p[key] : dflt }
    function setPref(name, key, v) {
        const all = JSON.parse(JSON.stringify(prefs))
        all[name] = Object.assign({}, all[name] || {})
        if (v === undefined || v === null || v === "") delete all[name][key]; else all[name][key] = v
        Config.set("screenPrefs", all)
    }
    readonly property var barScreens: list.filter(x => pref(x.name, "bar", true))
    readonly property var dockScreens: list.filter(x => pref(x.name, "dock", true))
    // a screen that isn't connected sends its things to the main one
    function nameOrMain(n) { return byName(n) ? n : mainName }
    function next(name) {
        const i = list.findIndex(x => x.name === name)
        return list.length ? list[(i + 1) % list.length] : null
    }
}
