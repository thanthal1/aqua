import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Daily message pager: one upbeat AQUA saying a day on a lime pager.
Gadget {
    id: g
    name: "quote"
    width: 300; height: 132
    glass: false
    readonly property var lines: [
        "Be like water: clear, calm, and quietly unstoppable.",
        "Every big wave started as a small ripple.",
        "Fresh air, fresh code, fresh start.",
        "Grow a little every day. The plant is watching.",
        "Bubbles rise because they're light. Travel light today.",
        "Glass is just sand that believed in itself.",
        "Today's forecast: 100% chance of getting things done.",
        "Clear skies are made, not found.",
        "The ocean doesn't hurry, yet it reaches every shore.",
        "Small wins, glossy finishes.",
        "Hydrate. Refresh. Repeat.",
        "There's always a horizon worth sailing toward.",
        "Let the stress float away like a bubble.",
        "Shine like the gloss on a brand-new orb.",
        "Green leaves, blue skies, good work."
    ]
    readonly property int day: Math.floor(Daylight.now.getTime() / 86400000)
    property int offset: 0
    Pager {
        anchors.fill: parent
        color: Theme.mix(Theme.lime, Theme.mint, 0.45)
        header: "♥ TODAY"
        mark: "AQUA"
        message: g.lines[(g.day + g.offset) % g.lines.length]
        onNext: g.offset++
    }
}
