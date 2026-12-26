import QtQuick
import QtQuick.Particles
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The living wallpaper. The photograph (graded per time of day by
// wallpapers/process.sh) is the art; on top of it go live layers placed
// from the image's meta.json:
//   - additive light shader: caustics + god rays below the waterline,
//     glitter on it, a slow glass sheen across everything
//   - bubbles rising inside the underwater zone
//   - droplets splashing from "spouts" (e.g. the water pouring from the globe)
//   - twinkling glints on highlights
//   - weather: rain, snow, lightning; cursor bubble trails and click bursts
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "aqua-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#04263F"
    mask: Region {}         // see the layer at the end

    property real t: 0
    // this screen's own wallpaper, or the one everywhere else shows
    readonly property string entry: Wallpapers.entryFor(modelData ? modelData.name : "")
    readonly property bool own: entry !== Wallpapers.current
    property var ownMeta: Wallpapers.defaultMeta
    onEntryChanged: ownMeta = Wallpapers.defaultMeta
    FileView {
        path: win.own && win.entry && !win.entry.startsWith("/") ? Wallpapers.dir + "/" + win.entry + "/meta.json" : ""
        printErrors: false
        onLoaded: { try { win.ownMeta = Object.assign({}, Wallpapers.defaultMeta, JSON.parse(text())) } catch (e) {} }
    }
    readonly property var meta: own ? ownMeta : Wallpapers.meta
    readonly property real motion: Math.max(0.3, Theme.motion)
    readonly property bool raining: Config.data.weatherReactive && (Weather.kind === "rain" || Weather.kind === "storm")
    readonly property bool snowing: Config.data.weatherReactive && Weather.kind === "snow"
    // Moving water costs a redraw of the whole screen every frame. Behind
    // windows, Full effects keep all of it going; Standard keep the picture
    // moving, slower, and let the particles run out (`quiet`); Reduced hold
    // it still (`resting`). So does a full-screen window, whatever the level,
    // and the lock screen, which has a picture of its own.
    readonly property int cover: Session.locked ? 2 : Niri.covered[modelData ? modelData.name : ""] || 0
    readonly property bool resting: cover === 2 || (cover === 1 && Theme.perf === "eco")
    readonly property bool quiet: cover === 1 && Theme.perf === "balanced"
    // Full effects use a particle system, which redraws at the screen's full
    // rate for as long as it runs. Standard moves the same things in groups,
    // in step with the light (Drift.qml); only rain and snow need the system.
    readonly property bool emits: Theme.ambient && Theme.perf === "max"
    readonly property bool drifts: Theme.perf === "balanced" && !quiet && Theme.ambient
    readonly property bool weather: Theme.ambient && !quiet && (raining || snowing)
    property real clock: 0        // seconds of movement, whatever the animation setting
    // the particles redraw at the screen's full rate for as long as they
    // run, so Eco leaves them out (a click still makes a burst: `playful`)
    readonly property bool lively: Theme.ambient && !resting
    property bool playful: false
    Timer { id: playEnds; interval: 2600; onTriggered: win.playful = false }
    function play() { if (Theme.animate && !emits) { playful = true; playEnds.restart() } }
    // Where the picture is on the screen, so that what belongs to a spot in it
    // (its water, spouts and glints) stays there however it's framed. While
    // the next one loads, the last one's place stands.
    property rect pic: Qt.rect(0, 0, width, height)
    readonly property WallpaperImage front: flip ? imgB : imgA
    readonly property rect placed: front.ready ? front.pic : Qt.rect(0, 0, 0, 0)
    onPlacedChanged: if (placed.width > 0) pic = placed
    // the water's surface, down the screen: see Wallpapers.surfaces
    readonly property var water: Wallpapers.waterOf(entry, meta)
    readonly property var surface: {
        if (water === null) return null
        if (water < 0) return 2
        const y = (pic.y + water * pic.height) / Math.max(1, height)
        return water === 0 || y <= 0 ? -0.1 : y >= 1 ? 2 : y
    }
    onSurfaceChanged: tell.restart()
    Component.onCompleted: tell.restart()
    Timer { id: tell; interval: 60; onTriggered: if (win.modelData) Wallpapers.tell(win.modelData.name, win.surface) }
    readonly property bool deep: surface !== null && surface < 0
    // above the water, for the fireflies (none in a picture taken under it)
    readonly property real sky: height * Math.max(0.3, (surface !== null && surface > 0 && surface < 1 ? surface : 0.7) - 0.05)

    Timer {
        // eco (and Power saver): the light drifts at 8 frames a second
        interval: Math.round(1000 / (Theme.perf === "eco" ? 8 : win.quiet && drift.live === 0 ? 12 : Math.min(Theme.fps, 30)))
        running: Theme.animate && !win.resting
        repeat: true
        onTriggered: { win.clock += interval / 1000; win.t += interval / 1000 * win.motion }
    }

    // ---- the photograph, cross-faded between variants/wallpapers ---------
    readonly property string src: own ? Wallpapers.imageOf(entry, Daylight.shownPhase, ownMeta) : Wallpapers.image(Daylight.shownPhase)
    property bool flip: false
    onSrcChanged: {
        if (!src) return
        // each photo keeps the layout of the wallpaper it shows, so a
        // cross-fade between two differently framed ones stays right
        const into = flip ? imgA : imgB
        into.entry = win.entry
        into.source = src
        flip = !flip
    }
    component Photo: WallpaperImage {
        property string entry: ""
        property bool front: false
        anchors.fill: parent
        layout: Wallpapers.layoutOf(entry)
        kind: Wallpapers.kindOf(source)
        // a GIF or video moves only while it's the one showing, the screen
        // isn't locked or hidden, and motion is on (Eco or 0% animation pauses it)
        playing: front && win.lively
        Behavior on opacity { NumberAnimation { duration: Math.max(1, Theme.lazy * 2); easing.type: Easing.InOutSine } }
    }
    Photo { id: imgA; front: !win.flip; opacity: win.flip ? 0 : 1 }
    Photo { id: imgB; front: win.flip; opacity: win.flip ? 1 : 0 }

    // ---- additive light ---------------------------------------------------
    // The layer saves drawing the light again for every particle frame. With
    // nothing but the light moving it would cost a second redraw per step.
    Item {
        anchors.fill: parent
        layer.enabled: win.emits
        layer.smooth: true
        layer.textureSize: Qt.size(Math.round(width * 0.9), Math.round(height * 0.9))
        visible: Theme.animate
        ShaderEffect {
            anchors.fill: parent
            blending: true
            property real time: win.t
            property real waterline: win.surface === null ? 2 : win.surface
            property real daylight: Daylight.daylight
            property real aspect: width / Math.max(1, height)
            property real strength: Theme.perf === "eco" ? 0.6 : 1.0
            property color tint: Theme.mix(Theme.ice, Theme.accent, 0.35)
            fragmentShader: Qt.resolvedUrl("shaders/light.frag.qsb")
            Behavior on daylight { NumberAnimation { duration: 4000 } }
        }
    }

    // ---- particles -------------------------------------------------------
    ParticleSystem { id: ps; running: win.emits || win.weather || win.playful || (Theme.ambient && !empty); paused: running && win.resting }

    // bubbles rising inside the underwater zone, fading as they near the surface
    Item {
        id: bubbleZone
        width: win.width
        y: win.deep ? 0 : win.surface === null || win.surface >= 1 ? win.height * 0.6 : Math.min(win.height, win.surface * win.height + 0.045 * win.pic.height)
        height: win.height - y
        // a taller zone holds each bubble longer: fewer of them, so there
        // are never more on the screen; and none in a puddle
        readonly property real rate: height < 60 ? 0 : Math.min(1, win.height * 0.42 / height)
    }
    // the style's particles: bubbles rising in the underwater zone (AQUA),
    // embers rising off the whole screen, leaves drifting down, or slow motes
    readonly property string pkind: Theme.particles
    readonly property bool falling: pkind === "leaves" || pkind === "petals"
    readonly property bool inZone: pkind === "bubbles"
    Emitter {
        system: ps; group: "bubble"
        enabled: win.emits
        x: win.inZone ? bubbleZone.x : 0; width: win.inZone ? bubbleZone.width : win.width
        y: win.falling ? -40 : win.inZone ? bubbleZone.y + bubbleZone.height - 20 : win.height - 20; height: 20
        emitRate: (win.inZone ? bubbleZone.rate : 1) * ({ bubbles: 5, embers: 6, leaves: 1.2, petals: 0.8, motes: 2.5, facets: 1.4 }[win.pkind] || 0) * win.motion
        lifeSpan: win.inZone ? bubbleZone.height / 55 * 1000 : win.falling ? win.height / (win.pkind === "petals" ? 24 : 38) * 1000 : win.height / (win.pkind === "facets" ? 22 : 70) * 1000
        lifeSpanVariation: 1500
        size: win.falling ? (win.pkind === "petals" ? 16 : 26) : win.pkind === "embers" ? 8 : win.pkind === "facets" ? 16 : 10
        sizeVariation: win.falling ? 14 : win.pkind === "embers" ? 10 : 16
        endSize: win.falling ? (win.pkind === "petals" ? 14 : 22) : win.pkind === "embers" ? 2 : win.pkind === "motes" ? 18 : win.pkind === "facets" ? 6 : 26
        velocity: AngleDirection { angle: win.falling ? 95 : 270; angleVariation: win.falling ? 25 : 8
                                   magnitude: win.falling ? (win.pkind === "petals" ? 24 : 38) : win.pkind === "bubbles" ? 55 : win.pkind === "embers" ? 85 : win.pkind === "facets" ? 22 : 30
                                   magnitudeVariation: win.falling ? 15 : 25 }
    }
    Wander { system: ps; groups: ["bubble"]; anchors.fill: parent; xVariance: win.falling ? 90 : win.pkind === "embers" ? 45 : 30; pace: win.falling ? 60 : 30 }
    // the bubbles pop when they reach the surface
    Age { system: ps; groups: ["bubble"]; enabled: win.inZone; x: 0; width: win.width; y: bubbleZone.y - 6; height: 12; lifeLeft: 0 }
    ImageParticle {
        id: specks
        system: ps; groups: ["bubble", "burst", "drop"]
        source: ({ embers: "../assets/ember.svg", leaves: "../assets/leaf.svg", petals: "../assets/petal.svg", motes: "../assets/mote.svg", facets: "../assets/facet.svg" }[win.pkind]) || "../assets/bubble.svg"
        color: win.pkind === "motes" ? Theme.accent : "white"
        alpha: win.pkind === "motes" ? 0.55 : win.pkind === "facets" ? 0.7 : 0.85; alphaVariation: 0.15
        rotationVariation: win.falling || win.pkind === "facets" ? 180 : 30
        rotationVelocityVariation: win.falling ? 60 : win.pkind === "facets" ? 40 : 0
        entryEffect: win.inZone ? ImageParticle.Scale : ImageParticle.Fade
    }

    // droplets splashing from spouts (the water pouring out of the globe)
    Repeater {
        model: win.meta.spouts || []
        Emitter {
            required property var modelData
            system: ps; group: "drop"
            enabled: win.emits
            x: win.pic.x + modelData[0] * win.pic.width - 20; y: win.pic.y + modelData[1] * win.pic.height - 10
            width: 40; height: 20
            emitRate: 9 * win.motion
            lifeSpan: 1600; lifeSpanVariation: 400
            size: 6; sizeVariation: 8; endSize: 3
            velocity: AngleDirection { angle: 250; angleVariation: 70; magnitude: 160; magnitudeVariation: 90 }
            acceleration: PointDirection { y: 420 }
        }
    }

    // Standard effects: the same specks, droplets and fireflies, in step
    Drift {
        id: drift
        readonly property bool turning: win.falling || win.pkind === "facets"
        readonly property real speed: ({ embers: 85, leaves: 38, petals: 24, motes: 30, facets: 22 })[win.pkind] || 55
        readonly property real ceiling: win.inZone ? bubbleZone.y : 0
        readonly property real tall: win.inZone ? bubbleZone.height : win.height
        clock: win.clock; on: win.drifts; keep: Theme.perf === "balanced" && Theme.animate
        rate: (win.inZone ? bubbleZone.rate : 1) * ({ bubbles: 5, embers: 6, leaves: 1.2, petals: 0.8, motes: 2.5, facets: 1.4 }[win.pkind] || 0) * win.motion
        life: tall / speed
        most: turning ? 1 : 3; spread: 70
        size: ({ bubbles: 36, embers: 18, leaves: 36, petals: 24, motes: 24, facets: 20 })[win.pkind] || 26
        strength: win.pkind === "motes" ? 0.55 : win.pkind === "facets" ? 0.7 : 1
        // motes take the style's accent colour, which an Image can't tint
        source: win.pkind !== "motes" ? specks.source
            : "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><defs><radialGradient id="g"><stop offset="0" stop-color="' + Theme.accent + '"/><stop offset="0.3" stop-color="' + Theme.accent + '" stop-opacity="0.7"/><stop offset="1" stop-color="' + Theme.accent + '" stop-opacity="0"/></radialGradient></defs><circle cx="32" cy="32" r="32" fill="url(#g)"/></svg>')
        place: (p, age, r) => [
            (win.inZone ? bubbleZone.x : 0) + r[0] * (win.inZone ? bubbleZone.width : win.width) + Math.sin(age * (0.5 + r[1] * 0.6) + r[2] * 6.3) * (win.falling ? 60 : 16),
            win.falling ? p * (tall + 80) - 40 : ceiling + 42 + (1 - p) * tall,
            win.inZone ? 0.55 + 0.45 * p : win.pkind === "embers" ? 1 - 0.7 * p : 1,
            Math.min(1, p * 12, (1 - p) * 10),
            turning ? r[1] * 360 + age * (r[2] - 0.5) * (win.falling ? 120 : 80) : 0 ]
    }
    Repeater {
        model: win.meta.spouts || []
        Drift {
            required property var modelData
            clock: win.clock; on: win.drifts; keep: drift.keep
            rate: 9 * win.motion; life: 1.6; most: 2; spread: 9; size: 14; strength: 1
            source: specks.source
            place: (p, age, r) => {
                const a = (180 + r[1] * 140) * Math.PI / 180, v = 70 + r[2] * 180
                return [win.pic.x + modelData[0] * win.pic.width + (r[0] - 0.5) * 40 + Math.cos(a) * v * age,
                        win.pic.y + modelData[1] * win.pic.height + Math.sin(a) * v * age + 210 * age * age, 1 - 0.5 * p, Math.min(1, p * 8, (1 - p) * 4), 0]
            }
        }
    }
    Drift {
        clock: win.clock; on: win.drifts && !win.deep && Daylight.daylight < 0.3; keep: drift.keep
        rate: 2.5; life: 7; size: 20; strength: 0.9; source: "../assets/glow.svg"
        place: (p, age, r) => [r[0] * win.width + Math.sin(age * 0.8 + r[2] * 6.3) * 45, r[1] * win.sky + Math.cos(age * 0.6 + r[3] * 6.3) * 35,
                               1, Math.min(1, p * 6, (1 - p) * 6), 0]
    }

    // twinkling glints on the picture's highlights
    Repeater {
        model: win.meta.glints || []
        Image {
            required property var modelData
            required property int index
            source: "../assets/sparkle.svg"
            width: 90; height: 90
            x: win.pic.x + modelData[0] * win.pic.width - width / 2
            y: win.pic.y + modelData[1] * win.pic.height - height / 2
            sourceSize: Qt.size(180, 180)
            // a quick flash every few seconds, each at its own pace
            readonly property real beat: Theme.ambient ? win.clock % (6.65 + index * 1.7) - 1.5 - index * 1.7 : -1
            opacity: beat < 0 ? 0 : beat < 0.45 ? 1 - (1 - beat / 0.45) ** 2 : beat < 1.35 ? 1 - ((beat - 0.45) / 0.9) ** 2 : 0
            visible: opacity > 0
            rotation: beat * 15
        }
    }

    // fireflies drifting above the water after dark
    Emitter {
        system: ps; group: "firefly"
        anchors { left: parent.left; right: parent.right }
        y: 0; height: win.sky
        enabled: win.emits && !win.deep && Daylight.daylight < 0.3
        emitRate: 2.5; lifeSpan: 7000; lifeSpanVariation: 3000
        size: 12; sizeVariation: 10
        velocity: PointDirection { xVariation: 15; yVariation: 10 }
    }
    Wander { system: ps; groups: ["firefly"]; anchors.fill: parent; xVariance: 60; yVariance: 60; pace: 60 }
    ImageParticle { system: ps; groups: ["firefly"]; source: "../assets/glow.svg"; alpha: 0.9; entryEffect: ImageParticle.Fade }

    // weather
    Emitter {
        system: ps; group: "rain"
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: -200 }
        height: 4
        enabled: win.weather && win.raining
        emitRate: Weather.kind === "storm" ? 260 : 140
        lifeSpan: 1400
        size: 28; sizeVariation: 14
        velocity: AngleDirection { angle: 100; angleVariation: 3; magnitude: 1100; magnitudeVariation: 200 }
    }
    ImageParticle { system: ps; groups: ["rain"]; source: "../assets/raindrop.svg"; alpha: 0.55; autoRotation: true; rotation: -90 }
    Emitter {
        system: ps; group: "snow"
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 4
        enabled: win.weather && win.snowing
        emitRate: 40; lifeSpan: 14000
        size: 8; sizeVariation: 8
        velocity: AngleDirection { angle: 95; angleVariation: 20; magnitude: 70; magnitudeVariation: 30 }
    }
    Wander { system: ps; groups: ["snow"]; anchors.fill: parent; xVariance: 80; pace: 80 }
    ImageParticle { system: ps; groups: ["snow"]; source: "../assets/snow.svg"; alpha: 0.9 }
    Rectangle {
        anchors.fill: parent
        color: "#E6FAFF"
        opacity: 0
        SequentialAnimation on opacity {
            running: Weather.kind === "storm" && Config.data.weatherReactive && win.lively && !win.quiet
            loops: Animation.Infinite
            PauseAnimation { duration: 14000 }
            NumberAnimation { to: 0.5; duration: 60 }
            NumberAnimation { to: 0.05; duration: 90 }
            NumberAnimation { to: 0.35; duration: 50 }
            NumberAnimation { to: 0; duration: 600 }
        }
    }

    // ---- cursor play -----------------------------------------------------
    Emitter {
        id: trail
        system: ps; group: "burst"
        width: 8; height: 8
        enabled: false
        lifeSpan: 2400
        size: 8; sizeVariation: 14
        velocity: AngleDirection { angle: 270; angleVariation: 40; magnitude: 50; magnitudeVariation: 40 }
        acceleration: PointDirection { y: -40 }
    }
    Emitter {
        id: pop
        system: ps; group: "burst"
        width: 4; height: 4
        enabled: false
        lifeSpan: 1800
        size: 12; sizeVariation: 22
        velocity: AngleDirection { angleVariation: 360; magnitude: 220; magnitudeVariation: 120 }
        acceleration: PointDirection { y: -120 }
    }
    // niri/aqua.kdl puts the wallpaper in the overview's backdrop, and niri
    // gives nothing in there any input. So the pointer is taken by a clear
    // layer of its own, right above it and below the gadgets.
    PanelWindow {
        screen: win.modelData
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "aqua-desktop"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            property real lastX: 0
            property bool petted: false      // this press is a pet's
            readonly property var pets: Pointer.hostOn(win.modelData)
            cursorShape: !pets ? Qt.ArrowCursor : pets.held ? Qt.ClosedHandCursor : pets.over ? Qt.OpenHandCursor : Qt.ArrowCursor
            onPositionChanged: m => {
                Pointer.x = m.x; Pointer.y = m.y; Pointer.screen = win.modelData; Pointer.onDesktop = true
                if (pets) pets.pointerMoved(m.x, m.y)
                if (petted || (pets && pets.over)) return
                if (Math.abs(m.x - lastX) > 14) { lastX = m.x; if (Theme.ambient) { win.play(); trail.x = m.x - 4; trail.y = m.y - 4; trail.burst(1) } }
            }
            onExited: Pointer.onDesktop = false
            onPressed: m => petted = m.button === Qt.LeftButton && pets !== null && pets.press(m.x, m.y)
            onReleased: if (petted && pets) pets.release()
            onCanceled: { if (petted && pets) pets.release(); petted = false }
            onClicked: m => {
                if (m.button === Qt.LeftButton && petted) return
                if (m.button === Qt.MiddleButton) { Daylight.cyclePhase(); Sound.play("swoosh"); return }
                if (m.button === Qt.RightButton) {
                    if (pets && pets.over) Ui.openSettings("desktop", 1, "pets"); else Ui.openStudio("add")
                    Sound.play("swoosh"); return
                }
                pop.x = m.x; pop.y = m.y
                win.play(); pop.burst(26)
                Sound.play("bubble")
                Stats.bubblesPopped += 26
                if (pets) pets.feed(m.x, m.y)
            }
        }
    }
}
