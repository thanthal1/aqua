import QtQuick
import qs.core

// What floats off the pets (hearts, notes, bubbles) and the food that sinks
// to the fish. A fixed handful of pictures, reused; stepped by the pets.
Item {
    id: fx
    anchors.fill: parent
    property int live: 0            // floating now
    property var food: []           // [{ x, y, t }], sinking
    readonly property int most: 12
    property real bed: height        // where the food comes to rest
    property int next: 0

    function emit(kind, x, y) {
        const p = pool.itemAt(next); next = (next + 1) % pool.count
        if (!p) return
        p.kind = kind; p.x0 = x + (Math.random() - 0.5) * 24; p.y0 = y; p.turn = Math.random() * 6.3
        p.size = 14 + Math.random() * 10; p.t = 0; p.x = p.x0; p.y = y
        live = Math.max(live, 1)
    }
    function burst(kind, x, y, n) { for (let i = 0; i < n; i++) emit(kind, x + (Math.random() - 0.5) * 40, y + (Math.random() - 0.5) * 20) }
    function drop(x, y) {
        const f = food.slice()
        for (let i = 0; i < 3 && f.length < most; i++) f.push({ x: x + (i - 1) * 16 + Math.random() * 8, y: y + Math.random() * 14, t: Math.random() * 6 })
        food = f
    }
    function nearest(x, y) {
        let best = null, d = 1e9
        for (const f of food) { const e = Math.hypot(f.x - x, f.y - y); if (e < d) { d = e; best = f } }
        return best
    }
    function eat(f) { food = food.filter(g => g !== f) }

    function step(dt) {
        let n = 0
        for (let i = 0; i < pool.count; i++) {
            const p = pool.itemAt(i)
            if (!p || p.t >= 1) continue
            n++
            p.t = Math.min(1, p.t + dt / 1.5)
            p.x = p.x0 + Math.sin(p.turn + p.t * 7) * 9; p.y = p.y0 - p.t * 74
        }
        live = n
        if (!food.length) return
        for (const f of food) { f.t += dt; f.y += 30 * dt; f.x += Math.sin(f.t * 3) * 10 * dt }
        if (food.some(f => f.y > bed)) food = food.filter(f => f.y <= bed)
        for (let i = 0; i < crumbs.count; i++) { const c = crumbs.itemAt(i), f = food[i]; if (c && f) { c.x = f.x - 5; c.y = f.y - 5 } }
    }
    Repeater {
        id: crumbs
        model: fx.food.length
        Image { required property int index; width: 11; height: 11; source: "../assets/pets/crumb.svg"; sourceSize: Qt.size(24, 24)
            x: fx.food[index] ? fx.food[index].x - 5 : -50; y: fx.food[index] ? fx.food[index].y - 5 : -50 }
    }
    Repeater {
        id: pool
        model: 18
        Image {
            property string kind: "heart"
            property real t: 1
            property real x0: 0
            property real y0: 0
            property real turn: 0
            property real size: 18
            width: size; height: size; sourceSize: Qt.size(48, 48)
            visible: t < 1
            source: kind === "bubble" ? "../assets/bubble.svg" : "../assets/pets/" + kind + ".svg"
            scale: Math.min(1, 0.4 + t * 4); opacity: Math.min(1, (1 - t) * 3)
        }
    }
}
