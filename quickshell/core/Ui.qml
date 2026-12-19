pragma Singleton
import QtQuick
import Quickshell

// Which overlays are open. One place, so keybinds (via IPC), the bar and
// the overlays themselves agree.
Singleton {
    property bool launcher: false
    property bool control: false
    property bool calendar: false
    property bool gadgets: true
    property bool dnd: false
    property bool btList: false       // Bluetooth device list open in the control center
    property bool wifiList: false
    property var gadgetMenu: null     // {uid, x, y}: right-click menu on a gadget
    property bool settings: false     // Settings window
    property string settingsPage: ""  // page id to show (settings/Pages.js)
    property int settingsSub: 0
    property string settingsKey: ""   // a setting to scroll to and highlight
    function openSettings(page, sub, key) {
        settingsKey = key || ""; settingsSub = sub || 0; settingsPage = ""; settingsPage = page || "general"
        settings = true; control = false
    }
    property bool studio: false       // Gadget Studio window
    property string studioEdit: ""    // uid of the custom gadget open in the Studio's editor
    property string studioTab: "add"  // add | desktop | edit
    function openStudio(tab, uid) { studioTab = tab || "add"; studioEdit = uid || studioEdit; studio = true; gadgetMenu = null }
    property string osd: ""          // "volume" | "brightness" | "aqua" | ""
    property string osdText: ""      // "aqua": the app's name
    property bool osdOn: false       // "aqua": switched on or off
    function flashOsd(kind, text, on) { osdText = text || ""; osdOn = !!on; osd = ""; osd = kind }
    property var focusedScreen: Quickshell.screens[0]
    function closeAll() { launcher = false; control = false; calendar = false; gadgetMenu = null }
}
