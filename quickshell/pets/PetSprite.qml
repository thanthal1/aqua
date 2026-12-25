import QtQuick

// One animal, showing one frame of its sheet (assets/pets). It doesn't run
// on its own: whoever owns it calls advance(), so all pets move in one step.
Item {
    id: s
    property string animal
    property string action: Object.keys(def.actions)[0]
    property real frame: 0          // within the action; it wraps round
    property bool toRight: false      // look right, for art that has a side
    readonly property var def: PetArt.sheets[animal] || { cell: [1, 1], columns: 1, fps: 24, actions: { idle: [0, 0] } }
    readonly property var range: def.actions[action] || Object.values(def.actions)[0]
    readonly property int count: range[1] - range[0] + 1
    readonly property int total: Math.max(...Object.values(def.actions).map(a => a[1])) + 1
    function has(name) { return def.actions[name] !== undefined }
    // start an action, unless it's already on
    function act(name) { if (action !== name) { frame = 0; action = name } }
    function advance(dt) { frame += dt * def.fps }

    height: 64
    width: height * def.cell[0] / def.cell[1]
    AnimatedSprite {
        anchors.fill: parent
        source: PetArt.sheets[s.animal] ? "../assets/pets/" + s.animal + ".png" : ""
        frameWidth: s.def.cell[0]; frameHeight: s.def.cell[1]; frameCount: s.total
        frameDuration: 1000; interpolate: false; paused: true
        currentFrame: s.range[0] + ((Math.floor(s.frame) % s.count) + s.count) % s.count
        transform: Scale { origin.x: s.width / 2; xScale: s.def.faces && s.toRight !== (s.def.faces === "right") ? -1 : 1 }
    }
}
