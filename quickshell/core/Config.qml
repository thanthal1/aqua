pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User-facing settings, persisted to ~/.config/aqua/settings.json.
// The file is watched: edit it by hand (or from the Control Center) and the
// desktop re-styles live. Missing file => written out with defaults.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/aqua"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/aqua"
    readonly property string shellDir: Quickshell.shellDir

    property alias data: adapter

    // convenience mirrors
    readonly property color accent: adapter.accent
    readonly property color accentSecondary: adapter.accentSecondary
    readonly property real transparency: adapter.transparency
    readonly property real animationIntensity: adapter.animationIntensity
    readonly property string performance: adapter.performance

    function set(key, value) { adapter[key] = value; file.writeAdapter() }
    function setIn(group, key, value) { adapter[group][key] = value; file.writeAdapter() }
    // AQUA's effects: "eco" (called Reduced), "balanced" (Standard) or "max"
    // (Full). Nothing to do with the computer's own power mode. The control
    // center's tile steps through them.
    function nextEffects() { set("performance", ({ max: "balanced", balanced: "eco" })[adapter.performance] || "max") }
    function save() { file.writeAdapter() }

    FileView {
        id: file
        path: root.dir + "/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: adapter
            property string style: "aqua"            // a pack in quickshell/styles or ~/.config/aqua/styles
            property bool styleWallpaper: false     // choosing a style also changes the wallpaper
            property string accent: "#00BFEA"
            property string accentSecondary: "#79D9B0"
            property bool setupDone: true           // false in a new install's settings: the first-run setup opens (welcome/Setup)
            property bool wallpaperColours: false   // the accent and blues follow the wallpaper (services/WallColours)
            property var wallColours: ({})          // what they are now: { accent, accent2, hue }
            // a folder name in ~/.local/share/aqua/wallpapers, or "auto" to rotate
            // the collection. The default is AQUA's own; if it isn't installed
            // the collection rotates instead
            property string wallpaper: "globe-ocean"
            property real rotateHours: 3
            property string wallpaperFolder: ""    // its images join the wallpapers, used as they are
            // how each wallpaper sits on screen, by its name or path:
            // { fit: fill|fit|stretch|center|tile, x, y (0–1), zoom }. Missing = fill, centred.
            property var wallpaperLayouts: ({})
            // where each wallpaper's water starts, by its name or path: 0–1 down
            // the picture, 0 = all underwater, -1 = no water. Missing = what its
            // meta.json says, or no water.
            property var wallpaperWater: ({})
            property bool wallpaperDaylight: true  // dawn/day/dusk/night versions; off = always day
            property bool weatherReactive: true
            property real animationIntensity: 1.0     // 0 = still, 1 = normal, 2 = maximal
            property real transparency: 0.5           // 0 = frosted, 1 = clear
            property string performance: "balanced"   // effects: max (Full) | balanced (Standard) | eco (Reduced)
            property bool terminalReady: true         // keep a kitty waiting, so terminals open at once
            property bool ecoOnPowerSaver: true       // Power saver profile → eco
            property bool sounds: true
            property real soundVolume: 0.55
            property bool typingSounds: true      // a bubble pop per key typed, in any app
            property real typingVolume: 0.6       // on top of soundVolume
            property string recordAudio: "system" // screen recordings: off | system | mic
            property bool recordCountdown: true   // 3-2-1 before a recording starts
            property string recordFolder: ""      // "" = ~/Videos/Recordings
            property string shotFolder: ""        // "" = ~/Pictures/Screenshots
            property bool use24h: false
            property string weatherLocation: ""        // "" = guess from IP, or "Paris", "48.85,2.35"
            property string units: "metric"           // metric | imperial
            property int lockAfterMinutes: 10
            property bool clipboardHistory: true   // the launcher's ";" list (memory only)
            property bool updateCheck: true        // look for a new AQUA release once a day
            property string lastSeenVersion: ""    // the release whose "What's new" you've seen (welcome/WhatsNew)
            property bool autoUpdate: false        // and install it by itself, while you're away
            property int screenOffMinutes: 0       // idle minutes before the screens turn off (0 = never)
            property int suspendMinutes: 0         // idle minutes before the computer sleeps (0 = never)
            property int sessionCountdown: 10      // seconds before restart / shut down / log out; 0 = at once
            property int batteryWarn: 20           // % at which a running-down battery warns (0 = never; 5% always does)
            property var pinned: ["firefox", "kitty", "org.kde.dolphin", "org.strawberrymusicplayer.strawberry", "org.gnome.Nautilus", "chromium", "mpv"]
            property var worldClocks: [
                { "name": "Tokyo", "tz": "Asia/Tokyo" },
                { "name": "London", "tz": "Europe/London" },
                { "name": "New York", "tz": "America/New_York" }
            ]
            // the top bar (bar/Bar.qml)
            property JsonObject nightLight: JsonObject {
                property bool enabled: false
                property string schedule: "sun"     // sun | times | always
                property int temp: 4000             // kelvin at night
                property string from: "21:00"
                property string to: "07:00"
            }
            property JsonObject bar: JsonObject {
                property string position: "top"     // top | bottom
                property string shape: "floating"   // floating (a pill, the orb overhanging) | full (attached to the edge) | framed (a frame round the screen)
                property real roundness: 1.0        // floating: 0 square … 1 fully rounded ends
                property bool outerCorners: true    // attached / framed: curves flowing from the bar into the screen
                property int frame: 10              // framed: the frame's width at the other three edges
                property string size: "normal"      // compact | normal | tall
                property bool autoHide: false       // slides away; the screen edge brings it back (not when framed)
                property bool orb: true             // the big overhanging AQUA orb at the start
            }
            // what's in the bar, by section (bar/BarWidgets.js lists them).
            // Top level: lists inside a nested JsonObject don't load.
            property var barLeft: ["workspaces", "window"]
            property var barCenter: ["clock"]
            property var barRight: ["media", "tray", "recording", "keyboard", "network", "volume", "battery", "notifications", "control"]
            // what's in the control center, in order: "wifi", or "wifi:s" for a size
            // (s, m, w: control/ControlItems.js). Empty = AQUA's own arrangement
            property var controlItems: []
            property string mainScreen: ""          // output name; "" = the first screen
            property var screenPrefs: ({})          // { "<output>": { bar, dock, wallpaper } }
            property bool dockEnabled: true         // false: no dock at all (the launcher and bar's taskbar instead)
            property bool dockAutoHide: false       // the dock slides away until the bottom edge is touched
            // window look, written into ~/.config/niri/aqua-rules.kdl (services/WindowRules)
            property JsonObject windows: JsonObject {
                property real activeOpacity: 1.0
                property real inactiveOpacity: 0.93
                property bool blurInactive: true
                property int cornerRadius: 16
                // the "Aqua look" (WindowRules.qml): off unless you turn it on
                property bool aquaAll: false        // every app, minus the ones you exclude
                property string aquaStyle: "sky"    // default palette
                property real aquaStrength: 0.5     // 0 = frame and glow only, 1 = deep tinted glass
                property bool aquaPageWallpaper: false  // Full Aqua 90%+: your wallpaper behind web pages
            }
            // niri's own options, only the ones you've chosen (services/NiriOptions)
            property var niri: ({})
            // per-app overrides, keyed by app-id:
            //   { "kitty": { "opacity": 0.85, "inactiveOpacity": 0.7, "blur": true, "floating": false,
            //               "aqua": true, "aquaStyle": "leaf" } }
            property var appRules: ({})
            property JsonObject bluetooth: JsonObject {
                property bool autoConnect: true     // reconnect remembered devices when Bluetooth comes on
                property bool hideUnnamed: true     // hide nearby devices that only have an address
            }
            property JsonObject pets: JsonObject {
                property bool jellyfish: true
                property bool fish: true
                property bool frog: true
                property bool penguin: true
                property bool cat: true
                property bool butterfly: true
                property bool robot: true
                property bool climber: true
            }
        }
    }
}
