import QtQuick

// Bubbles, leaves, embers and the like for Standard effects. A particle
// system redraws the whole wallpaper at the screen's full rate for as long
// as one speck is alive. Here everything moves in one step, on the same tick
// as the moving light, so the bubbles add no redraws of their own; and up to
// `most` specks, spaced out, share one movement.
Item {
    id: d
    property real clock: 0          // seconds; each change is one step
    property bool on: false         // off: what's on its way finishes, nothing new starts
    property bool keep: true        // false: gone at once
    property real rate: 1           // specks a second
    property real life: 8           // seconds each one lasts
    property int most: 1
    property real spread: 0         // how far apart a group's specks are
    property real size: 20          // largest size; each is 55–100% of it
    property real strength: 0.85    // opacity
    property url source
    // (p, age, r) -> [x, y, scale, opacity, rotation]: where a group is,
    // p (0–1) through its life; r is four random numbers of its own
    property var place
    property int live: 0

    onClockChanged: {
        let n = 0
        for (let i = 0; i < groups.count; i++) {
            const g = groups.itemAt(i)
            if (!g) continue
            const span = life * (0.85 + 0.3 * g.pace), k = clock / span + i / groups.count, c = Math.floor(k)
            if (c !== g.cycle) {
                // the first turn is skipped, so a fresh set drifts in one by one
                g.visible = on && g.cycle !== -1
                g.cycle = c
                g.r = [Math.random(), Math.random(), Math.random(), Math.random()]
            }
            if (!g.visible) continue
            n++
            const at = place(k - c, (k - c) * span, g.r)
            g.x = at[0]; g.y = at[1]; g.scale = at[2]; g.opacity = at[3] * strength; g.rotation = at[4]
        }
        live = n
    }
    Repeater {
        id: groups
        model: d.keep && d.rate > 0 && (d.on || d.live > 0) ? Math.max(1, Math.round(d.rate * d.life * 2 / (d.most + 1))) : 0
        Item {
            id: group
            required property int index
            readonly property real pace: Math.random()
            property int cycle: -1
            property var r: [0, 0, 0, 0]
            visible: false
            Repeater {
                model: 1 + group.index % d.most
                Image {
                    required property int index
                    readonly property int px: Math.ceil(d.size * 1.25)
                    // spaced around the group's middle, never touching
                    readonly property real turn: group.pace * 6.28 + index * 2.09
                    width: d.size * (0.55 + 0.45 * ((group.pace * 7 + index * 0.37) % 1)); height: width
                    x: (d.most > 1 ? Math.cos(turn) * d.spread : 0) - width / 2
                    y: (d.most > 1 ? Math.sin(turn) * d.spread * 0.6 : 0) - height / 2
                    source: d.source; sourceSize: Qt.size(px, px)
                }
            }
        }
    }
}
