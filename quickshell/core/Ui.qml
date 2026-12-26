pragma Singleton
import QtQuick
import Quickshell

// Which overlays are open. One place, so keybinds (via IPC), the bar and
// the overlays themselves agree.
Singleton {
    property bool launcher: false
    property string launcherPrefill: ""   // opens the launcher already typed (":" emoji, ";" clipboard)
    property bool control: false
    property bool calendar: false
    property bool gadgets: true
    property bool dnd: false
    property bool btList: false       // Bluetooth device list open in the control center
    property bool wifiList: false
    property bool controlEdit: false  // arranging what's in the control center
    function editControl() { wifiList = false; btList = false; settings = false; controlEdit = true; control = true }
    property var gadgetMenu: null     // {uid, x, y}: right-click menu on a gadget
    property bool settings: false     // Settings window
    property bool setup: false        // the first-run setup window (welcome/Setup)
    property bool whatsNew: false     // the "What's new" window (welcome/WhatsNew)
    property string settingsPage: ""  // page id to show (settings/Pages.js)
    property int settingsSub: 0
    property string settingsKey: ""   // a setting to scroll to and highlight
    function openSettings(page, sub, key) {
        settingsKey = key || ""; settingsSub = sub || 0; settingsPage = ""; settingsPage = page || "general"
        settings = true; control = false
    }
    property bool fullscreen: false       // a full-screen window hides every screen, the bar too (shell.qml)
    property real dockSpan: 0             // the dock's width on the main screen, for the pets (Dock.qml)
    // The bar's little motions (the start button's ring, the workspace's glow,
    // the sun, the battery's bubbles) are for when the pointer is there; they'd
    // have the screen redrawn all day otherwise. `barBeat` is their clock, in
    // seconds. It runs on until the glow is at its fullest, then rests.
    property bool barHover: false
    property real barBeat: 0
    OnBeat {
        on: Theme.ambient && (barHover || barBeat % 3.2 > 0.15)
        onStepped: dt => barBeat = (barBeat + dt) % 86400
    }
    property bool desktopCovered: false   // gadgets and pets rest: windows hide every desktop (set by shell.qml)
    property bool studio: false       // Gadget Studio window
    property string studioEdit: ""    // uid of the custom gadget open in the Studio's editor
    property string studioTab: "add"  // add | desktop | edit
    function openStudio(tab, uid) { studioTab = tab || "add"; studioEdit = uid || studioEdit; studio = true; gadgetMenu = null }
    property string osd: ""          // "volume" | "brightness" | "aqua" | ""
    property string osdText: ""      // "aqua": the app's name
    property bool osdOn: false       // "aqua": switched on or off
    property string osdSub: ""       // "keys": the small line
    property string osdGlyph: ""     // "keys": its glyph
    function flashOsd(kind, text, on, sub, glyph) { osdText = text || ""; osdOn = !!on; osdSub = sub || ""; osdGlyph = glyph || ""; osd = ""; osd = kind }
    property var focusedScreen: Quickshell.screens[0]   // kept in step with niri by shell.qml (Screens.focused)
    property string popupName: ""                       // the screen whose bar opened a popup
    // the bar's shape (settings.bar), for the bar and whatever opens beside it
    readonly property bool barBottom: Config.data.bar.position === "bottom"
    readonly property bool barFramed: Config.data.bar.shape === "framed"
    readonly property bool barFull: Config.data.bar.shape === "full" || barFramed     // attached to the edge
    readonly property int barH: ({ compact: 36, normal: 44, tall: 54 })[Config.data.bar.size] || 44
    readonly property int barMargin: barFull ? 0 : 8
    readonly property real barRoundness: Math.max(0, Math.min(1, Config.data.bar.roundness))
    readonly property bool barAutoHide: Config.data.bar.autoHide && !barFramed
    // the curves where an attached bar (or the frame) meets the screen
    readonly property bool outerCorners: barFull && Config.data.bar.outerCorners
    readonly property int cornerR: Theme.r(22)
    // the colour of the bar's glass where the corners and frame meet it: its
    // bottom (ocean tint + accent glow) under a top bar, its glossy top over
    // a bottom one, composited the way GlassPanel stacks them
    readonly property color edgeGlass: {
        if (barBottom) {
            const base = Qt.lighter(Theme.glassFill, 1 + 0.25 * Theme.glassGradient)
            const g = 0.55 * Theme.glassGloss, a = 1 - (1 - base.a) * (1 - g)
            return Theme.alpha(Theme.mix(base, Qt.rgba(1, 1, 1, 1), a > 0 ? g / a : 0), a)
        }
        const a1 = 0.22 + (1 - Theme.clarity) * 0.15, a2 = 0.30 * Theme.glassGlow
        // a touch stronger: the bar has the compositor's blur behind it, the curves don't
        const a = Math.min(1, 1 - (1 - a1) * (1 - a2) + 0.14)
        return Theme.alpha(Theme.mix(Theme.ocean, Theme.accent, a > 0 ? a2 / a : 0), a)
    }
    readonly property int frameT: barFramed ? Math.max(2, Math.min(40, Config.data.bar.frame)) : 0
    // from the screen edge to just past the bar: where panels under it start
    readonly property int barReach: barMargin + barH + 12 + (outerCorners ? 4 : 0)
    // room the dock keeps at the bottom (for panels that reach down)
    readonly property int dockReach: Config.data.dockEnabled && !Config.data.dockAutoHide ? 96 : 16 + frameT
    function closeAll() { launcher = false; control = false; calendar = false; gadgetMenu = null }
}
