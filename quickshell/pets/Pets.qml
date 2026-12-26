import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Desktop creatures. One full-screen Bottom-layer surface (above the
// wallpaper and gadgets, under every window) with an empty input mask: the
// wallpaper hands on the presses that land on a pet (core/Pointer.qml). The
// notification robot lives in pets/Robot.qml, on the notification layer.
// Each one can be switched off in Settings (settings.json -> pets).
//
// Everyone belongs somewhere: the fish and the jellyfish in the wallpaper's
// water, the cat, the penguin and the climber on the ground (the bottom edge
// of the screen, or the top of the dock), the frog behind the dock, the
// butterfly in the air. They all move in one step (`step`), so a full
// desktop of pets redraws no more than one.
//
// A pet that can be touched has poke(), and rub() if it likes being stroked.
// One that can be picked up has `air`, vx, vy and carry(dt).
PanelWindow {
    id: pets
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Screens.main
    visible: primary && Theme.animate && ["jellyfish", "fish", "frog", "penguin", "cat", "butterfly", "climber"].some(on)

    WlrLayershell.namespace: "aqua-pets"
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    readonly property real sw: width
    readonly property real sh: height
    readonly property bool dock: Config.data.dockEnabled && !Config.data.dockAutoHide && Screens.dockScreens.indexOf(modelData) >= 0
    readonly property real dockLeft: dock ? (sw - Ui.dockSpan) / 2 : sw
    readonly property real dockRight: dock ? (sw + Ui.dockSpan) / 2 : 0
    readonly property real dockTop: sh - 80
    readonly property real floor: sh - 3
    // The water, as this screen's wallpaper shows it. A wallpaper that
    // doesn't say has the lower part of the screen; one without water, or
    // with too little of it, has no fish and no jellyfish (`wet`).
    readonly property var surface: { const s = Wallpapers.surfaces[modelData ? modelData.name : ""]; return s === undefined ? null : s }
    readonly property bool wet: surface === null || Wallpapers.deepEnough(surface, sh)
    readonly property real shore: surface !== null && surface > 0 && surface < 1 ? surface * sh : -1
    readonly property real seaTop: surface === null ? sh * 0.45 : Math.max(56, shore + 24)
    onWetChanged: if (!wet) { over = null; held = null; pressed = null; fx.food = [] }
    readonly property real seaBottom: sh - (dock ? 90 : 20)
    function rnd(a, b) { return a + Math.random() * (b - a) }
    function clamp(v, a, b) { return Math.max(a, Math.min(b, v)) }
    function on(name) { return Config.data.pets[name] !== false }
    function overDock(c) { return dock && c > dockLeft && c < dockRight }

    // ── The pointer ──────────────────────────────────────────────────────
    readonly property bool here: Pointer.onDesktop && Pointer.screen === modelData
    property var over: null         // the pet under it
    property var held: null         // the pet in hand
    property var pressed: null
    property real gx: 0             // where in the pet it was taken
    property real gy: 0
    property real downX: 0
    property real downY: 0
    property real px: 0
    property real py: 0
    property real moved: 0          // since the last step
    property real speed: 0          // of the pointer, a second
    property real still: 0          // seconds since it moved
    property real hvx: 0
    property real hvy: 0
    property real rubbed: 0
    // Resting (Reduced effects) they hold still, but wake up when touched
    property real awake: 0
    readonly property bool lively: Theme.desktopAmbient || awake > 0
    readonly property bool music: Media.playing && lively

    Component.onCompleted: if (primary) Pointer.host = pets
    onPrimaryChanged: if (primary) Pointer.host = pets
    Component.onDestruction: if (Pointer.host === pets) Pointer.host = null

    function everyone() {
        const all = [blob, penguin, cat, fly, jelly]
        for (let i = 0; i < school.count; i++) all.push(school.itemAt(i))
        return all.filter(p => p && p.visible)
    }
    function at(x, y) {
        for (const p of everyone()) if (x > p.x - 12 && x < p.x + p.width + 12 && y > p.y - 12 && y < p.y + p.height + 12) return p
        return peek.visible && frog.out > 0.5 && y < peek.y + peek.height && Math.abs(x - peek.x - frog.x - frog.width / 2) < 34 && y > peek.y + frog.y - 4 ? peek : null
    }
    function pointerMoved(x, y) {
        const d = Math.hypot(x - px, y - py)
        moved += d; px = x; py = y
        if (pressed) {
            if (!held && pressed.carry && Math.hypot(x - downX, y - downY) > 7) { held = pressed; held.air = false; hvx = hvy = 0; Sound.play("drop", 0.6) }
            return
        }
        const now = at(x, y)
        if (now !== over) { over = now; rubbed = 0 }
        // stroking: the pointer going to and fro over it
        else if (over && over.rub && d < 80) { rubbed += d; if (rubbed > 150) { rubbed = 0; awake = 5; over.rub() } }
    }
    function press(x, y) {
        const p = at(x, y)
        if (!p) return false
        awake = 6
        pressed = p; downX = px = x; downY = py = y; gx = x - p.x; gy = y - p.y
        return true
    }
    function release() {
        const h = held, p = pressed
        held = null; pressed = null
        if (h) { h.vx = clamp(hvx, -1700, 1700); h.vy = clamp(hvy, -1700, 1700); h.air = true; awake = 6 }
        else if (p) p.poke()
    }
    // a click in the water is supper
    function feed(x, y) { if (wet && y > seaTop && school.count) { fx.drop(x, y); awake = 9 } }

    // Let go: it falls, bounces off the walls, and lands on the dock or the
    // floor. `base` is where its feet are. True once it has come to rest.
    function fall(it, dt) {
        it.vy += 1700 * dt; it.vx *= 1 - 0.5 * dt
        it.x += it.vx * dt
        if (it.x < 0) { it.x = 0; it.vx = Math.abs(it.vx) * 0.5 } else if (it.x > sw - it.width) { it.x = sw - it.width; it.vx = -Math.abs(it.vx) * 0.5 }
        const was = it.base
        it.base += it.vy * dt
        if (it.base < it.height) { it.base = it.height; it.vy = Math.max(0, it.vy) }
        if (shore > 0 && was < shore && it.base >= shore && it.vy > 350) splash(it.x + it.width / 2)
        const g = overDock(it.x + it.width / 2) && was <= dockTop + 2 ? dockTop : floor
        if (it.base < g || it.vy < 0) return false
        it.base = g
        if (it.vy > 420) { Sound.play("drop", Math.min(0.8, it.vy / 1800)); it.vy *= -0.32; it.vx *= 0.7; return false }
        it.vy = 0
        return true
    }
    // The same for a swimmer, until it's back in the water
    function plunge(it, dt) {
        it.vy += 1500 * dt
        it.x += it.vx * dt; it.y += it.vy * dt
        if (it.x < 0 || it.x > sw - it.width) { it.x = clamp(it.x, 0, sw - it.width); it.vx *= -0.5 }
        if (it.y < 0) { it.y = 0; it.vy = Math.max(0, it.vy) }
        if (it.y < seaTop) return false
        if (it.vy > 200 && shore > 0) splash(it.x + it.width / 2)
        it.vy = Math.min(it.vy, 260) * 0.6; it.vx *= 0.4
        return true
    }
    // Keeps a swimmer in the water. When the water itself moved (another
    // wallpaper), it swims there.
    function within(y, h, dt) {
        const c = clamp(y, seaTop, Math.max(seaTop, seaBottom - h))
        return Math.abs(c - y) < 6 ? c : y + (c - y) * Math.min(1, dt * 2.5)
    }
    function splash(x) { fx.burst("bubble", x, shore + 14, 7); Sound.play("bubble", 0.7) }
    function sway() { return clamp(hvx * 0.03, -34, 34) }

    // The artwork runs at 24 frames a second, and so does this. Full moves
    // them more finely, and so does having one in your hand.
    property real last: 0
    readonly property bool busy: held !== null || cat.leap > 0 || cat.air || penguin.air || blob.air || jelly.air || fx.live > 0 || awake > 0
    Timer {
        interval: Theme.perf === "max" || pets.held || cat.air || penguin.air || blob.air ? 20 : 42
        running: pets.visible && !Session.locked && !Ui.fullscreen && (Theme.desktopAmbient || pets.here || pets.busy)
        repeat: true
        onRunningChanged: { pets.last = 0; if (!running) penguin.stand() }
        onTriggered: {
            const now = Date.now(), dt = pets.last ? Math.min(0.1, (now - pets.last) / 1000) : 0.03
            pets.last = now
            pets.step(dt)
        }
    }
    function step(dt) {
        if (awake > 0) awake = Math.max(0, awake - dt)
        const s = moved / dt
        speed += (s - speed) * Math.min(1, dt * 10); still = moved < 2 ? still + dt : 0; moved = 0
        if (held) {
            // follow the hand, a little behind
            const wx = px - gx, wy = py - gy, k = Math.min(1, dt * 22)
            const dx = (wx - held.x) * k, dy = (wy - held.y) * k
            hvx += (dx / dt - hvx) * Math.min(1, dt * 14); hvy += (dy / dt - hvy) * Math.min(1, dt * 14)
            held.x += dx
            if (held.base !== undefined) held.base += dy; else held.y += dy
            held.carry(dt)
            awake = Math.max(awake, 2)
        } else if (!pressed && here) over = at(px, py)
        else if (!here) over = null
        fx.step(dt)
        // one that's pressed waits to see whether it's being picked up
        for (const p of everyone()) if (p !== held && p !== pressed) p.step(dt)
        if (peek.visible && peek !== pressed) peek.step(dt)
    }

    // ── Fish: they cross the water, come for food, look at a pointer that
    //    keeps still, and scatter from one that doesn't ──────────────────
    Repeater {
        id: school
        model: pets.on("fish") && pets.wet ? 4 : 0
        Item {
            id: swimmer
            required property int index
            readonly property var kind: [["tropical_fish", 72, 62], ["fish", 60, 78], ["blowfish", 60, 44], ["tropical_fish", 48, 70]][index]
            property bool ltr: index % 2 === 0
            property real wait: 1 + index * 3
            property real t: index * 1.7
            property real lane: 0
            property real vx: 0
            property real vy: 0
            property bool air: false
            property real scare: 0
            property real fat: 0             // rounder with every bite, for a while
            width: body.width; height: body.height
            x: -300
            transform: Scale { origin.x: swimmer.width / 2; origin.y: swimmer.height / 2; xScale: 1 + swimmer.fat * 0.7; yScale: 1 + swimmer.fat }
            function newLane() { lane = pets.rnd(pets.seaTop + 12, Math.max(pets.seaTop + 13, pets.seaBottom - height - 12)) }
            function dart(fromX, fromY) {
                const a = Math.atan2(y + height / 2 - fromY, x + width / 2 - fromX)
                vx = Math.cos(a) * 330; vy = Math.sin(a) * 150; ltr = vx > 0; scare = 1.1
            }
            function poke() {
                Sound.play("drop"); fx.burst("bubble", x + width / 2, y, 3)
                // one blows itself up instead of leaving
                if (kind[0] === "blowfish") { fat = 0.55; vy = -40 } else dart(Pointer.x, Pointer.y)
            }
            function carry(dt) { body.advance(dt * 2.6); body.rotation = pets.sway() + Math.sin(t * 22) * 9; t += dt; wait = 0 }
            function step(dt) {
                if (air) {
                    t += dt; body.advance(dt * 2.6); body.rotation += vx * 0.25 * dt
                    if (pets.plunge(swimmer, dt)) { air = false; body.rotation = 0; ltr = vx > 0; newLane(); scare = 0.8 }
                    return
                }
                if (!pets.lively) return
                if (fat > 0) fat = Math.max(0, fat - dt * (fat > 0.3 ? 0.12 : 0.012))
                if (wait > 0) {
                    wait = fx.food.length ? Math.min(wait, 0.4 + index * 0.5) - dt : wait - dt
                    if (wait > 0) return
                    x = ltr ? -width : pets.sw
                    vx = 0; vy = 0; newLane(); y = lane
                }
                t += dt
                const cx = x + width / 2, cy = y + height / 2, top = kind[2]
                let wx = (ltr ? 1 : -1) * top * (1 + 0.25 * Math.sin(t * 2.1)), wy = pets.clamp((pets.clamp(lane, pets.seaTop + 12, pets.seaBottom - height) + Math.sin(t * 0.7) * 10 - y) * 1.2, -40, 40), pull = 3
                const inWater = pets.here && pets.py > pets.seaTop && pets.py < pets.seaBottom
                const gap = Math.hypot(pets.px - cx, pets.py - cy)
                const f = fx.nearest(cx, cy)
                if (scare > 0) { scare -= dt; wx = vx * 0.97; wy = vy * 0.9; pull = 1.5; if (scare <= 0) lane = pets.clamp(y, pets.seaTop + 12, pets.seaBottom - height) }
                else if (inWater && pets.speed > 1800 && gap < 130) { dart(pets.px, pets.py); return }
                else if (inWater && gap < 75) { wx *= 0.3; wy *= 0.3; pull = 5 }   // close by: it stops to look, and can be caught
                else if (f) {
                    const dx = f.x - cx, dy = f.y - cy, d = Math.max(1, Math.hypot(dx, dy)), v = top * 2.3
                    wx = dx / d * v; wy = dy / d * v; pull = 4; lane = y
                    if (d < width * 0.42) { fx.eat(f); fat = Math.min(0.3, fat + 0.045); fx.emit(Math.random() < 0.4 ? "heart" : "bubble", cx, y); Sound.play("drop", 0.5) }
                } else if (inWater && pets.still > 1.2 && gap < 520 && index < 3) {
                    // what's this? They gather round it, each on its own side
                    const a = t * 0.5 + index * 2.1, tx = pets.px + Math.cos(a) * 78 - cx, ty = pets.py + Math.sin(a) * 46 - cy
                    wx = pets.clamp(tx * 1.4, -top * 1.5, top * 1.5); wy = pets.clamp(ty * 1.4, -70, 70); lane = y
                }
                vx += (wx - vx) * Math.min(1, dt * pull); vy += (wy - vy) * Math.min(1, dt * pull)
                x += vx * dt; y = pets.within(y + vy * dt, height, dt)
                if (Math.abs(vx) > 14) ltr = vx > 0
                body.rotation = pets.clamp(vy * 0.25, -24, 24) * (ltr ? 1 : -1)
                body.advance(dt * pets.clamp(Math.hypot(vx, vy) / 60, 0.6, 3))
                if (x < -width - 4 && !ltr || x > pets.sw + 4 && ltr) { ltr = !ltr; scare = 0; wait = pets.rnd(4, 13) }
            }
            PetSprite { id: body; animal: swimmer.kind[0]; height: swimmer.kind[1]; toRight: swimmer.ltr }
        }
    }

    // ── Jellyfish: each stroke of its tentacles pushes it up, then it
    //    sinks. Come slowly and it stays; rush it and it's gone ──────────
    Item {
        id: jelly
        visible: pets.on("jellyfish") && pets.wet
        width: bell.width; height: bell.height
        x: pets.sw * 0.7; y: (pets.seaTop + pets.seaBottom) / 2
        rotation: pets.held === jelly ? pets.sway() : pets.clamp(vx * 0.25, -22, 22)
        property real vx: 0
        property real vy: 0
        property bool air: false
        property real goalX: pets.sw * 0.7
        property real goalY: 0
        property real think: 0
        property real fright: 0
        property real glow: 0
        function poke() { fright = 1.6; glow = 1; fx.burst("bubble", x + width / 2, y + 20, 5); Sound.play("bubble", 0.8) }
        function carry(dt) { bell.advance(dt * 2) }
        function step(dt) {
            if (glow > 0) glow = Math.max(0, glow - dt * 0.7)
            if (air) { bell.advance(dt * 2); if (pets.plunge(jelly, dt)) air = false; return }
            const cx = x + width / 2, cy = y + height / 2
            const near = pets.here && Math.hypot(pets.px - cx, pets.py - cy) < 210
            if (near && pets.speed > 1800) fright = 1.2
            if (fright > 0) {
                fright -= dt
                goalX = cx + (cx > Pointer.x ? 260 : -260); goalY = cy > Pointer.y ? pets.seaBottom : pets.seaTop; think = 3
            } else if (!pets.lively && Math.hypot(vx, vy) < 6) return
            think -= dt
            if (think <= 0) {
                goalX = pets.rnd(60, pets.sw - 60 - width); goalY = pets.rnd(pets.seaTop, Math.max(pets.seaTop + 1, pets.seaBottom - height)); think = pets.rnd(9, 18)
            }
            bell.advance(dt * (fright > 0 ? 2 : pets.music ? 1.35 : 1))
            const p = (bell.frame % bell.count) / bell.count
            // the part of the stroke where the tentacles close (pets.json)
            if (p > bell.def.push[0] && p < bell.def.push[1]) {
                vy -= (y > goalY ? 95 : 22) * dt * (fright > 0 ? 2 : 1)
                vx += pets.clamp((goalX - x) * 0.4, -55, 55) * dt * (fright > 0 ? 4 : 1)
            }
            vy += 11 * dt
            vx *= 1 - 0.7 * dt; vy *= 1 - 0.9 * dt
            x = pets.clamp(x + vx * dt, 10, pets.sw - width - 10)
            const ny = y + vy * dt
            y = pets.within(ny, height, dt)
            if (y !== ny) vy *= 0.5
        }
        // it lights up when touched
        Image { anchors.centerIn: bell; anchors.verticalCenterOffset: -20; width: 210; height: 210; source: "../assets/glow.svg"; sourceSize: Qt.size(128, 128)
            visible: jelly.glow > 0; opacity: jelly.glow * 0.8; scale: 1.2 - jelly.glow * 0.3 }
        PetSprite { id: bell; animal: "jellyfish"; height: 118; opacity: 0.94 }
    }

    // ── Butterfly: now and then one flutters by. Keep the pointer still and
    //    it may come and sit on it ───────────────────────────────────────
    PetSprite {
        id: fly
        visible: pets.on("butterfly")
        animal: "butterfly"; height: 52
        x: -80
        property string doing: "away"
        property bool ltr: true
        property real t: 0
        property real wait: 6
        property real shy: 0             // seconds until it would sit down again
        property real baseX: 0
        property real baseY: 300
        readonly property bool out: visible && doing !== "away"
        function flit() { doing = "leave"; t = 0; ltr = Math.random() < 0.5; shy = 25; fx.emit("heart", x + width / 2, y); Sound.play("toggle", 0.5) }
        function poke() { flit() }
        function step(dt) {
            if (!pets.lively) return
            t += dt
            if (shy > 0) shy -= dt
            const invited = pets.here && pets.still > 2.5 && shy <= 0 && !pets.over
            if (doing === "away") {
                wait -= dt
                if (invited) wait = 0
                if (wait > 0) return
                doing = "cross"; t = 0; ltr = Math.random() < 0.5
                // one time in three it comes by low, where the cat can see it
                const low = cat.visible && Math.random() < 0.34
                baseY = low ? pets.floor - 250 : pets.rnd(130, Math.max(140, (pets.shore > 0 ? pets.shore : pets.sh * 0.7) - 170))
                baseX = ltr ? -80 : pets.sw + 30; x = baseX; y = baseY
            }
            const tilt = (ltr ? 1 : -1) * (24 + 12 * Math.cos(t * 1.1))
            if (doing === "sit") {
                // wings slowly open and shut
                advance(dt * 0.35)
                rotation += (-8 - rotation) * Math.min(1, dt * 5)
                if (!pets.here || pets.speed > 260 || t > 14) flit()
                return
            }
            advance(dt)
            if (doing === "cross" && invited) { doing = "visit"; t = 0 }
            if (doing === "visit") {
                const tx = pets.px - width / 2, ty = pets.py - height + 8, d = Math.hypot(tx - x, ty - y)
                if (!pets.here || pets.speed > 400) { doing = "cross"; baseX = x; baseY = y; return }
                ltr = tx > x
                const k = Math.min(1, dt * (d < 60 ? 3 : 1.1))
                x += (tx - x) * k; y += (ty - y) * k + Math.sin(t * 6) * Math.min(d, 60) * 0.03
                rotation = tilt * Math.min(1, d / 120)
                if (d < 5) { doing = "sit"; t = 0; fx.emit("heart", x + width / 2, y) }
                return
            }
            const v = (pets.sw + 160) / (doing === "leave" ? 7 : 16)
            if (doing === "leave") { baseX = x; baseY = Math.max(60, y - 40 * dt) } else baseX = x
            x = baseX + (ltr ? v : -v) * dt
            y = doing === "leave" ? baseY + Math.sin(t * 5) * 2 : baseY + (Math.sin(t * 1.1) * 46 + Math.sin(t * 2.7) * 16) * Math.min(1, t)
            rotation = tilt
            if (x < -90 || x > pets.sw + 40) { doing = "away"; wait = pets.rnd(16, 32) }
        }
    }

    // ── Penguin: waddles about, follows a pointer near the ground, dances to
    //    music, and slides on its belly when thrown ──────────────────────
    PetSprite {
        id: penguin
        visible: pets.on("penguin")
        animal: "penguin"; height: 70
        // beside the dock, where it can be seen; all along without one
        readonly property bool beside: pets.dock && pets.sw - pets.dockRight > width + 90
        readonly property real from: beside ? pets.dockRight + 12 : 110
        readonly property real to: pets.sw - width - (beside ? 12 : 110)
        x: pets.sw * 0.85; y: base - height - hop
        transformOrigin: Item.Bottom
        property real base: pets.floor
        property bool air: false
        property real vx: 0
        property real vy: 0
        property real hop: 0
        property real joy: 0             // seconds of being pleased
        property real slide: 0           // speed on its belly
        property real up: 0              // seconds since it stopped sliding
        property real goal: x
        property real wait: 3
        property real beat: 0
        function poke() { joy = 1.3; fx.emit("heart", x + width / 2, y); Sound.play("toggle", 0.7) }
        function rub() { joy = 2; fx.burst("heart", x + width / 2, y, 2) }
        function stand() { act("idle"); frame = 0; hop = 0 }
        function carry(dt) { act("walk"); advance(dt * 2.6); rotation = pets.sway(); hop = 0; slide = 0 }
        function step(dt) {
            if (air) {
                advance(dt * 2.6); rotation = pets.clamp(rotation + vx * 0.12 * dt, -60, 60)
                if (pets.fall(penguin, dt)) { air = false; slide = Math.abs(vx) > 140 ? vx : 0; up = 0; wait = 0.8; goal = x }
                return
            }
            if (slide !== 0) {
                // down on its belly, feet in the air
                act("idle"); frame = 0
                rotation += ((slide > 0 ? 78 : -78) - rotation) * Math.min(1, dt * 14)
                x += slide * dt; slide -= Math.sign(slide) * Math.min(Math.abs(slide), 420 * dt)
                if (x < 4 || x > pets.sw - width - 4) { x = pets.clamp(x, 4, pets.sw - width - 4); slide *= -0.5 }
                if (Math.abs(slide) < 25) { slide = 0; joy = 0.9; fx.emit("heart", x + width / 2, y) }
            } else rotation += (0 - rotation) * Math.min(1, dt * 7)
            // off the end of the dock, it drops
            if (base < pets.floor - 4 && !pets.overDock(x + width / 2)) { vx = slide; vy = 0; air = true; slide = 0; return }
            if (slide !== 0) return
            if (!pets.lively && joy <= 0) { stand(); return }
            if (joy > 0) {
                joy -= dt; hop = Math.abs(Math.sin(joy * 9)) * 16
                act("walk"); advance(dt * 2.4)
                if (joy <= 0) hop = 0
                return
            }
            // someone near the ground? It waddles over
            const c = x + width / 2
            const called = pets.here && pets.py > pets.floor - 230 && Math.abs(pets.px - c) < 520
            if (called && Math.abs(pets.px - c) > 60) { goal = pets.clamp(pets.px - width / 2, base < pets.floor - 4 ? 0 : from, to); if (Math.abs(goal - x) > 20) wait = 0 }
            if (wait > 0) {
                wait -= dt
                if (pets.music) {
                    beat += dt; act("walk"); advance(dt * 1.3); hop = Math.abs(Math.sin(beat * 5.6)) * 7
                    if (Math.random() < dt * 0.5) fx.emit("note", c, y)
                } else { act("idle"); advance(dt); hop = 0 }
                if (wait <= 0) goal = pets.rnd(from, to)
                return
            }
            hop = 0
            const d = goal - x
            act("walk"); advance(dt * (called ? 1.6 : 1))
            // a step forward with each lean to the side
            x += Math.sign(d) * Math.min(Math.abs(d), (called ? 82 : 46) * Math.abs(Math.sin(frame / count * 2 * Math.PI)) * dt)
            // stop upright, not mid-step
            if (Math.abs(d) < 14 && frame % count < 1.5) wait = called ? 0.5 : pets.rnd(4, 12)
        }
    }

    // ── Cat: hunts the pointer, or a butterfly that comes too low. Purrs
    //    when stroked, and always lands on its feet ──────────────────────
    PetSprite {
        id: cat
        visible: pets.on("cat")
        animal: "cat"; height: 80
        readonly property real home: 46
        x: home; y: base - height - lift
        // it stands on the floor, or on top of the dock
        property real base: pets.floor
        property real from: pets.floor
        property real to: pets.floor
        function groundAt(left) { return pets.overDock(left + width / 2) ? pets.dockTop : pets.floor }
        toRight: true
        property bool air: false
        property real vx: 0
        property real vy: 0
        property real lift: 0
        property real leap: 0            // seconds left in this leap
        property real span: 0.42
        property real reach: 0           // how far this leap goes
        property real peak: 0            // and how high
        property real wait: 2
        property bool stretching: false
        property real quiet: 0           // seconds since it last had anything to do
        property real purr: 0
        property real sulk: 0            // poked too often: it goes home
        property real pokes: 0
        function poke() {
            pokes++
            if (pokes > 3) { pokes = 0; purr = 0; sulk = 7; wait = 0; toRight = x < pets.sw / 2; jump(toRight ? 130 : -130, 40); Sound.play("swoosh", 0.5); return }
            purr = 0; jump(0, 46); fx.emit("heart", x + width / 2, y); Sound.play("drop")
        }
        function rub() { if (sulk > 0) return; purr = 2.6; pokes = 0; stretching = false; fx.emit("heart", x + width / 2, y + 8); Sound.play("toggle", 0.4) }
        function carry(dt) { leap = 0; lift = 0; purr = 0; act("leap"); frame = count * 0.78; rotation = pets.sway() }
        // One jump, from gathering itself to landing. A run is a chain of low
        // ones that never stop between (`flow`); a high one takes as long as
        // gravity says.
        property bool flow: false
        function jump(dist, high, run) {
            from = base; to = groundAt(pets.clamp(x + dist, 4, pets.sw - width - 4))
            if (to !== from) { high = to < from ? 62 : 34; run = false }
            reach = dist; peak = high; flow = run === true; stretching = false
            span = leap = flow ? 0.30 + Math.abs(dist) * 0.0006 : 0.26 + Math.sqrt(8 * high / 2600)
        }
        function step(dt) {
            if (air) {
                if (Math.abs(vx) > 60) toRight = vx > 0
                act("leap"); frame = count * (vy < 200 ? 0.5 : 0.78)
                rotation += (0 - rotation) * Math.min(1, dt * 6)
                if (pets.fall(cat, dt)) { air = false; vx = 0; rotation = 0; act("idle"); frame = 0; wait = 1.2 }
                return
            }
            if (leap > 0) {
                const before = 1 - leap / span
                leap = Math.max(0, leap - dt)
                const now = 1 - leap / span
                // off the ground between these two moments
                const up = flow ? 0 : 0.17, down = flow ? 1 : 0.86
                const u = pets.clamp((now - up) / (down - up), 0, 1), v = pets.clamp((before - up) / (down - up), 0, 1)
                act("leap"); frame = (flow ? 0.14 + 0.78 * now : now) * (count - 1)
                x = pets.clamp(x + reach * (u - v), 4, pets.sw - width - 4)
                lift = peak * 4 * u * (1 - u)
                base = from + (to - from) * u
                // the body follows the arc: nose up, then nose down
                const slope = u > 0 && u < 1 ? (peak * 4 * (1 - 2 * u) - (to - from)) / Math.max(90, Math.abs(reach)) : 0
                const tilt = pets.clamp(Math.atan(slope) * 57.3 * (flow ? 0.35 : 0.6), -30, 34) * (toRight ? -1 : 1)
                rotation += (tilt - rotation) * Math.min(1, dt * 16)
                if (peak > 70 && fly.out && Math.hypot(fly.x - x, fly.y - y) < 90) fly.flit()   // missed it
                if (leap === 0) {
                    const ran = flow
                    lift = 0; flow = false; wait = peak > 70 ? pets.rnd(0.8, 2) : 0
                    if (!ran) { act("idle"); frame = 0 }
                }
                return
            }
            rotation += (0 - rotation) * Math.min(1, dt * 12)
            base += (groundAt(x) - base) * Math.min(1, dt * 12)   // the dock can grow or go away
            if (pokes > 0) pokes = Math.max(0, pokes - dt * 0.35)
            if (purr > 0) {
                purr -= dt; act("idle"); advance(dt * 0.6)
                lift = 1.2 * Math.abs(Math.sin(purr * 38))   // you can feel it
                if (Math.random() < dt * 1.6) fx.emit("heart", x + width / 2, y + 8)
                if (purr <= 0) { lift = 0; wait = 2 }
                return
            }
            if (sulk > 0) sulk -= dt
            const low = fly.out && fly.y > base - 380 && fly.x > 0 && fly.x < pets.sw
            const chase = sulk <= 0 && (pets.here || (pets.lively && low))
            if (!chase && !pets.lively) { act("idle"); frame = 0; return }
            const tx = pets.here ? pets.px : fly.x + fly.width / 2, ty = pets.here ? pets.py : fly.y + fly.height / 2
            quiet = chase ? 0 : quiet + dt
            const d = (chase ? tx - width / 2 : home) - x
            if (wait > 0) wait -= dt
            // under the pointer it holds still, to be stroked
            if (pets.over === cat) { act("idle"); advance(dt * 0.5); return }
            if (Math.abs(d) > (chase ? 46 : 20) && (chase || wait <= 0)) {
                toRight = d > 0
                quiet = 0
                // it runs if the artwork can, and bounds along if not
                if (has("run") && groundAt(x + Math.sign(d) * 50) === groundAt(x)) { act("run"); advance(dt); x += Math.sign(d) * Math.min(Math.abs(d), (chase ? 300 : 130) * dt); return }
                jump(Math.sign(d) * Math.min(Math.abs(d), chase ? 130 : 62), chase ? 17 : 6, true)
                return
            }
            const above = base - height - ty
            if (chase && wait <= 0 && above > 60 && above < 330) { toRight = Math.abs(d) > 6 ? d > 0 : toRight; jump(d, pets.clamp(above - 20, 40, 230)); return }
            // nothing to chase: a good stretch now and then, or a nap
            if (quiet > 25 && has("sleep")) { act("sleep"); advance(dt); return }
            act("idle")
            if (stretching) { advance(dt); if (frame >= count) { frame = 0; stretching = false; wait = pets.music ? 0.3 : pets.rnd(5, 11) } }
            else if (wait <= 0 && pets.lively) stretching = true
        }
    }

    // ── Climber: a gel blob that inches up the screen edge, then falls.
    //    The bounciest one to throw ──────────────────────────────────────
    Image {
        id: blob
        visible: pets.on("climber")
        source: "../assets/pets/blob.svg"
        width: 52; height: 52; sourceSize: Qt.size(128, 128); mipmap: true
        x: pets.sw - width; y: base - height
        property real base: pets.floor
        property bool air: false
        property real vx: 0
        property real vy: 0
        property string doing: "rest"
        property real t: 0
        property real wait: 8
        property real squash: 1
        property int bounces: 0
        transform: Scale { origin.x: 26; origin.y: 52; yScale: blob.squash; xScale: 2 - blob.squash }
        function next(what) { doing = what; t = 0 }
        function poke() {
            Sound.play("bubble", 0.8); fx.burst("bubble", x + 26, y, 3)
            vx = (Math.random() - 0.5) * 300; vy = -620; bounces = 0; air = true
        }
        function carry(dt) { t += dt; squash = 1.1 + pets.clamp(Math.abs(pets.hvy) * 0.0002, 0, 0.2) + 0.03 * Math.sin(t * 20); rotation = pets.sway(); bounces = 0 }
        function step(dt) {
            t += dt
            if (air) {
                // gel: it keeps more of each bounce than the others
                const down = vy
                rotation *= 1 - Math.min(1, dt * 4)
                const rest = pets.fall(blob, dt)
                if (down > 420 && vy < 0 && ++bounces < 6) { vy = -down * 0.62; squash = 0.62 }
                squash += (Math.min(1.22, 1 + Math.abs(vy) / 5000) - squash) * Math.min(1, dt * 12)
                if (rest) { air = false; bounces = 0; rotation = 0; next("wobble") }
                return
            }
            if (base < pets.floor - 4 && x < pets.sw - width - 2 && !pets.overDock(x + 26)) { vx = 60; vy = 0; air = true; return }
            if (!pets.lively) return
            const ground = base > pets.floor - 4 ? pets.floor : base
            if (doing === "rest") {
                squash = pets.music ? 1 - 0.13 * Math.abs(Math.sin(t * 5.6)) : 1 - 0.04 * Math.sin(t * 2.2)
                if (pets.music && Math.random() < dt * 0.35) fx.emit("note", x + 26, y)
                if (t > wait) next("climb")
            } else if (doing === "climb") {
                // stretch, then pull itself up
                const s = Math.sin(t * 4)
                squash = 1 + 0.10 * s
                base -= Math.max(0, s) * 62 * dt
                rotation = -14
                if (base < pets.sh * 0.4) next("hang")
            } else if (doing === "hang") {
                squash = 1 + 0.03 * Math.sin(t * 22)
                if (t > 1.6) { vx = -50; vy = 0; air = true }
            } else if (doing === "wobble") {
                squash = 1 - 0.38 * Math.exp(-t * 4) * Math.cos(t * 17)
                if (t > 1.5) next(x < pets.sw * 0.66 ? "back" : "out")
            } else {
                // a stroll in little hops, out along the floor and back
                const s = Math.abs(Math.sin(t * 4.5)), dir = doing === "out" ? -1 : 1
                squash = 0.9 + 0.14 * s
                x += dir * 62 * dt
                if (dir < 0 && x < pets.sw * 0.66) next("back")
                else if (dir > 0 && x >= pets.sw - width) { x = pets.sw - width; base = ground; squash = 1; wait = pets.rnd(10, 22); next("rest") }
            }
        }
    }

    // ── Frog: pops up from behind the dock and croaks. Click it and it
    //    ducks, to come up somewhere else; the cat makes it duck too ─────
    Item {
        id: peek
        visible: pets.on("frog")
        width: frog.width + 60; height: 150; clip: true
        x: pets.sw / 2 - 150; y: (pets.dock ? pets.sh - 72 : pets.sh) - height
        property real t: 0
        property real wait: 5
        property real stay: 7
        property bool croaked: false
        property int caught: 0           // in a row, before it has had enough
        function poke() {
            Sound.play("bubble"); fx.burst(caught === 4 ? "heart" : "bubble", x + width / 2, y + 60, caught === 4 ? 8 : 3)
            caught = (caught + 1) % 5
            stay = Math.min(stay, t)
            again = caught ? pets.rnd(0.5, 1.4) : 12
        }
        property real again: 0           // comes up again this soon
        function step(dt) {
            if (!pets.lively && wait > 0) return
            if (wait > 0) {
                wait -= dt
                if (wait > 0) return
                t = 0; croaked = false; stay = again > 0 ? 2.6 : pets.rnd(5, 9); again = 0
                const half = Math.max(120, (pets.dock ? Ui.dockSpan : 500) / 2 - 60)
                x = pets.sw / 2 + pets.rnd(-half, half) - width / 2
            }
            t += dt
            frog.advance(dt)
            if (t < stay && cat.visible && cat.base < pets.floor - 20 && Math.abs(cat.x + cat.width / 2 - x - width / 2) < 110) stay = t
            // up with a little overshoot, down quickly
            const rise = Math.min(1, t / 0.45), down = pets.clamp((t - stay) / 0.2, 0, 1), o = rise - 1
            frog.out = (1 + 2.7 * o * o * o + 1.7 * o * o) * (1 - down)
            if (!croaked && t > stay * 0.45) { croaked = true; if (Math.random() < 0.7) croak.t = 0 }
            if (croak.t < 1) croak.t = Math.min(1, croak.t + dt / 1.1)
            if (down >= 1) { if (again <= 0) caught = 0; wait = again > 0 ? again : pets.rnd(8, 20); croak.t = 1 }
        }
        PetSprite { id: frog; property real out: 0; animal: "frog"; height: 68
            x: 30; y: peek.height - out * (height - 4)
            // it puffs up to croak, and nods to music
            transformOrigin: Item.Bottom
            scale: 1 + 0.09 * Math.sin(Math.min(1, croak.t * 2.5) * Math.PI) + (pets.music ? 0.05 * Math.sin(peek.t * 11) : 0) }
        Image { id: croak; property real t: 1
            source: "../assets/bubble.svg"; sourceSize: Qt.size(48, 48); width: 24; height: 24
            x: frog.x + frog.width - 6 + Math.sin(t * 7) * 5; y: peek.height - 58 - t * 62
            scale: 0.3 + t * 0.8; opacity: t >= 1 ? 0 : Math.min(1, t * 8, (1 - t) * 4) }
    }

    PetFx { id: fx; bed: pets.seaBottom }
}
