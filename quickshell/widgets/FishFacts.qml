import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Fish-o-Fax: a coral pager that pages through true fish facts.
Gadget {
    id: g
    name: "fishFacts"
    width: 300; height: 132
    glass: false
    readonly property var facts: [
        "Clownfish are all born male; the dominant one can become female.",
        "A group of jellyfish is called a smack (or a bloom).",
        "Seahorse fathers carry the eggs and give birth.",
        "Parrotfish sleep in a mucus bubble they make each night.",
        "Some sharks must keep swimming to push water over their gills.",
        "Goldfish can recognise their owners and learn simple tricks.",
        "Flying fish can glide more than 200 metres above the waves.",
        "Octopuses have three hearts and blue blood.",
        "Coral reefs cover under 1% of the ocean floor but host about a quarter of marine species.",
        "Pufferfish draw patterns in the sand to attract mates.",
        "Electric eels are actually a kind of knifefish, not true eels.",
        "Mudskippers can walk, and breathe through their skin.",
        "Whale sharks are the largest fish alive, and eat plankton.",
        "Betta fish build bubble nests at the water's surface.",
        "Sunfish can lay hundreds of millions of eggs at once."
    ]
    property int i: Math.floor(Math.random() * facts.length)
    Timer { interval: 240000; running: true; repeat: true; onTriggered: g.i = (g.i + 1) % g.facts.length }
    Pager {
        anchors.fill: parent
        color: "#FF9A62"
        header: "≈ FISH FACT"
        mark: "FISH-O-FAX"
        message: g.facts[g.i]
        onNext: { g.i = (g.i + 1) % g.facts.length; Sound.play("bubble", 0.4) }
    }
}
