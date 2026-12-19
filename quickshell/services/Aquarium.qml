pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The persistent aquarium. Fish have names, colours, a personality and a
// hunger level that rises in real time (so it keeps ticking across
// reboots). Feed them from the gadget; a well-fed tank occasionally gets a
// new fish. Nobody dies here — hungry fish just sulk at the bottom.
Singleton {
    id: aq
    readonly property var names: ["Bubbles", "Nemo-ish", "Captain Fin", "Splash", "Coral", "Pixel", "Glimmer", "Mango",
        "Sir Blub", "Azure", "Kiwi", "Ripple", "Marina", "Sprite", "Pebble", "Lagoon", "Zephyr", "Tidbit"]
    readonly property var palettes: [["#FFB648", "#FF6A3D"], ["#00BFEA", "#007ACD"], ["#B9ED73", "#3FAF6A"],
        ["#FF8AC8", "#C04A9A"], ["#FFE38A", "#E0A020"], ["#A4B9F4", "#5A6FD0"], ["#79D9B0", "#147F91"]]
    readonly property var traits: ["shy", "curious", "zoomy", "lazy", "show-off", "philosophical"]

    property alias fish: a.fish
    property alias lastFed: a.lastFed
    property alias food: a.food
    property real now: Date.now()

    // hunger 0..100: +1 every 9 minutes since the fish's last meal
    function hunger(f) { return Math.max(0, Math.min(100, (f.fullness || 0) + (now - (f.fedAt || now)) / 540000)) }
    readonly property real avgHunger: fish.length ? fish.reduce((s, f) => s + hunger(f), 0) / fish.length : 0
    readonly property string mood: avgHunger < 30 ? "happy" : avgHunger < 70 ? "peckish" : "hungry"

    function feed() {
        const t = Date.now()
        a.fish = a.fish.map(f => Object.assign({}, f, { fullness: 0, fedAt: t, meals: (f.meals || 0) + 1 }))
        a.lastFed = t
        a.food = a.food + 1
        // every 10 meals while the tank is happy: a new friend (max 9)
        if (a.food % 10 === 0 && a.fish.length < 9) spawn()
        Sound.play("bubble")
    }
    function spawn() {
        const used = a.fish.map(f => f.name)
        const free = names.filter(n => !used.includes(n))
        const pal = palettes[Math.floor(Math.random() * palettes.length)]
        a.fish = a.fish.concat([{
            name: free[Math.floor(Math.random() * free.length)] || "Fish #" + (a.fish.length + 1),
            c1: pal[0], c2: pal[1],
            size: 0.7 + Math.random() * 0.6,
            speed: 0.6 + Math.random() * 0.9,
            trait: traits[Math.floor(Math.random() * traits.length)],
            born: Date.now(), fedAt: Date.now(), fullness: 0, meals: 0
        }])
    }

    FileView {
        id: file
        path: Config.stateDir + "/aquarium.json"
        onAdapterUpdated: writeAdapter()
        onLoaded: if (a.fish.length === 0) { aq.spawn(); aq.spawn(); aq.spawn() }
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) { aq.spawn(); aq.spawn(); aq.spawn(); writeAdapter() } }
        JsonAdapter {
            id: a
            property var fish: []
            property real lastFed: 0
            property int food: 0
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: aq.now = Date.now() }
}
