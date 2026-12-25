import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// Desktop creatures. One full-screen Bottom-layer surface (above the
// wallpaper and gadgets, under every window) with an empty input mask, so
// they live on the desktop and never steal a click. The notification robot
// lives in pets/Robot.qml, on the notification layer.
// Each one can be switched off in the Control Center (settings.json -> pets).
PanelWindow {
    id: pets
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Screens.main
    visible: primary && Theme.animate

    WlrLayershell.namespace: "aqua-pets"
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region {}

    readonly property real sw: width
    readonly property real sh: height
    readonly property real dockTop: sh - 68          // the dock shelf's top edge
    readonly property real barBottom: 52
    function rnd(a, b) { return a + Math.random() * (b - a) }
    function on(name) { return Config.data.pets[name] !== false }

    component Emoji: Text {
        font.family: "Noto Color Emoji"
        font.pixelSize: 34
        renderType: Text.QtRendering
    }

    // ── Jellyfish ────────────────────────────────────────────────────────
    Item {
        id: jelly
        visible: pets.on("jellyfish")
        width: 70; height: 120
        x: pets.sw * 0.7; y: pets.sh * 0.5
        property real phase: 0
        property real pulse: 1
        NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 2200; loops: Animation.Infinite; running: jelly.visible && Theme.desktopAmbient }
        Behavior on x { NumberAnimation { duration: 3800; easing.type: Easing.InOutSine } }
        Behavior on y { NumberAnimation { duration: 1600; easing.type: Easing.OutQuad } }
        Timer {
            interval: 2200; running: jelly.visible && (Theme.desktopAmbient || Pointer.onDesktop); repeat: true
            onTriggered: {
                // flee the pointer, otherwise wander upward then sink back
                // (while resting it only flees)
                let dx = pets.rnd(-120, 120), dy = pets.rnd(-140, -40)
                const near = Pointer.onDesktop && Math.hypot(Pointer.x - jelly.x, Pointer.y - jelly.y) < 260
                if (!near && !Theme.desktopAmbient) return
                if (near) {
                    dx = (jelly.x - Pointer.x) > 0 ? 180 : -180; dy = (jelly.y - Pointer.y) > 0 ? 80 : -160
                }
                jelly.x = Math.max(40, Math.min(pets.sw - 120, jelly.x + dx))
                let ny = jelly.y + dy
                if (ny < 90) ny = pets.sh - 260
                jelly.y = ny
                squeeze.restart()
            }
        }
        SequentialAnimation { id: squeeze
            NumberAnimation { target: jelly; property: "pulse"; to: 0.78; duration: 380; easing.type: Easing.OutQuad }
            NumberAnimation { target: jelly; property: "pulse"; to: 1.0; duration: 900; easing.type: Easing.OutElastic } }
        // slow sink between pulses
        NumberAnimation on y { running: false }
        opacity: 0.85
        // tentacles
        Repeater {
            model: 6
            Shape {
                required property int index
                readonly property real bx: 14 + index * 8.5
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: index % 2 ? 2 : 3.5
                    strokeColor: index % 2 ? Qt.rgba(1, 0.75, 0.9, 0.7) : Qt.rgba(0.6, 0.95, 1, 0.7)
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    startX: bx; startY: 38
                    PathQuad { x: bx + 6 * Math.sin(jelly.phase + index); y: 80 * jelly.pulse + 30
                               controlX: bx - 10 * Math.sin(jelly.phase + index * 0.7); controlY: 60 }
                    PathQuad { x: bx + 10 * Math.sin(jelly.phase * 1.3 + index); y: 116 * jelly.pulse + 4
                               controlX: bx - 8 * Math.cos(jelly.phase + index); controlY: 98 * jelly.pulse }
                }
            }
        }
        // bell
        Shape {
            width: 70; height: 46
            preferredRendererType: Shape.CurveRenderer
            transform: Scale { origin.x: 35; origin.y: 40; xScale: 2 - jelly.pulse; yScale: jelly.pulse }
            ShapePath {
                strokeWidth: 1.5; strokeColor: Qt.rgba(1, 1, 1, 0.9)
                fillGradient: RadialGradient {
                    centerX: 35; centerY: 30; centerRadius: 40; focalX: 30; focalY: 14
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.9) }
                    GradientStop { position: 0.45; color: Qt.rgba(1, 0.72, 0.9, 0.65) }
                    GradientStop { position: 1; color: Qt.rgba(0.0, 0.75, 0.92, 0.45) }
                }
                startX: 2; startY: 40
                PathCubic { x: 68; y: 40; control1X: 0; control1Y: -8; control2X: 70; control2Y: -8 }
                PathQuad { x: 35; y: 40; controlX: 52; controlY: 46 }
                PathQuad { x: 2; y: 40; controlX: 18; controlY: 46 }
            }
        }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.aqua; shadowBlur: 0.9; shadowVerticalOffset: 0; shadowOpacity: 0.8 }
    }

    // ── School of fish above the dock ────────────────────────────────────
    Repeater {
        model: pets.on("fish") ? 4 : 0
        Item {
            id: swimmer
            required property int index
            readonly property var pal: [["#FFB648", "#FF6A3D"], ["#00BFEA", "#007ACD"], ["#B9ED73", "#3FAF6A"], ["#FF8AC8", "#C04A9A"]][index]
            property bool ltr: index % 2 === 0
            width: f.width; height: f.height
            y: pets.dockTop - 120 - index * 26
            property real wobble: 0
            SequentialAnimation on wobble { loops: Animation.Infinite; running: Theme.desktopAmbient
                NumberAnimation { to: 8; duration: 900 + index * 200; easing.type: Easing.InOutSine }
                NumberAnimation { to: -8; duration: 900 + index * 200; easing.type: Easing.InOutSine } }
            transform: Translate { y: swimmer.wobble }
            Fish { id: f; width: 50 - swimmer.index * 4; height: 28 - swimmer.index * 2; c1: swimmer.pal[0]; c2: swimmer.pal[1]; facingLeft: !swimmer.ltr }
            SequentialAnimation on x {
                loops: Animation.Infinite; running: Theme.desktopAmbient
                PauseAnimation { duration: 4000 + swimmer.index * 2500 }
                NumberAnimation { from: swimmer.ltr ? -80 : pets.sw + 80; to: swimmer.ltr ? pets.sw + 80 : -80
                    duration: 16000 + swimmer.index * 3000; easing.type: Easing.InOutSine }
                ScriptAction { script: swimmer.ltr = !swimmer.ltr }
                PauseAnimation { duration: 9000 + swimmer.index * 4000 }
            }
        }
    }

    // ── Frog: lives on the dock, hops between spots, croaks bubbles ──────
    Item {
        id: frog
        visible: pets.on("frog")
        width: 40; height: 40
        x: pets.sw / 2 - 260; y: pets.dockTop - 36
        property real hop: 0
        Emoji { anchors.centerIn: parent; text: "🐸"; font.pixelSize: 32; transform: [Scale { origin.x: 17; xScale: frog.facingLeft ? -1 : 1 }, Translate { y: -frog.hop }] }
        property bool facingLeft: false
        Behavior on x { NumberAnimation { duration: 520; easing.type: Easing.InOutQuad } }
        Timer {
            interval: 7000; running: frog.visible && Theme.desktopAmbient; repeat: true
            onTriggered: {
                if (Math.random() < 0.3) { croak.start(); return }
                const nx = pets.sw / 2 + pets.rnd(-300, 300)
                frog.facingLeft = nx < frog.x
                frog.x = nx
                jump.restart()
            }
        }
        SequentialAnimation { id: jump
            NumberAnimation { target: frog; property: "hop"; to: 46; duration: 260; easing.type: Easing.OutQuad }
            NumberAnimation { target: frog; property: "hop"; to: 0; duration: 260; easing.type: Easing.InQuad } }
        Image {
            id: croakBubble
            source: "../assets/bubble.svg"; width: 18; height: 18; sourceSize: Qt.size(36, 36)
            x: 26; y: -10; opacity: 0; scale: 0.2
        }
        ParallelAnimation { id: croak
            NumberAnimation { target: croakBubble; property: "scale"; from: 0.2; to: 1.6; duration: 900 }
            NumberAnimation { target: croakBubble; property: "y"; from: -4; to: -50; duration: 900 }
            SequentialAnimation { NumberAnimation { target: croakBubble; property: "opacity"; to: 1; duration: 100 }
                                  NumberAnimation { target: croakBubble; property: "opacity"; to: 0; duration: 800 } } }
    }

    // ── Penguin: waddles along the shoreline (the wallpaper's waterline) ──
    Item {
        id: penguin
        visible: pets.on("penguin")
        width: 30; height: 30
        y: pets.sh * (Wallpapers.meta.waterline || 0.62) - 26
        property bool ltr: true
        Emoji { anchors.centerIn: parent; text: "🐧"; font.pixelSize: 24; transform: Scale { origin.x: 17; xScale: (!penguin.ltr) ? -1 : 1 }
            SequentialAnimation on rotation { loops: Animation.Infinite; running: Theme.desktopAmbient
                NumberAnimation { to: 9; duration: 260 } NumberAnimation { to: -9; duration: 260 } } }
        SequentialAnimation on x {
            loops: Animation.Infinite
            running: penguin.visible && Theme.desktopAmbient
            PauseAnimation { duration: 5000 }
            NumberAnimation { from: 90; to: pets.sw * 0.45; duration: 30000 }
            PauseAnimation { duration: 6000 }
            ScriptAction { script: penguin.ltr = false }
            NumberAnimation { from: pets.sw * 0.45; to: 90; duration: 30000 }
            ScriptAction { script: penguin.ltr = true }
            PauseAnimation { duration: 20000 }
        }
    }

    // ── Cat: chases the pointer over the desktop, naps otherwise ─────────
    Item {
        id: cat
        visible: pets.on("cat")
        width: 44; height: 44
        x: 60; y: pets.dockTop - 40
        readonly property bool chasing: Pointer.onDesktop
        property bool facingLeft: false
        Emoji { anchors.centerIn: parent; text: cat.chasing ? "🐈" : "🐱"; font.pixelSize: 34; transform: Scale { origin.x: 17; xScale: (!cat.facingLeft) ? -1 : 1 }
            SequentialAnimation on y { running: cat.chasing; loops: Animation.Infinite
                NumberAnimation { to: -4; duration: 140 } NumberAnimation { to: 0; duration: 140 } } }
        Emoji { visible: !cat.chasing; x: 30; y: -18; text: "💤"; font.pixelSize: 16
            SequentialAnimation on opacity { loops: Animation.Infinite; running: !cat.chasing && Theme.desktopAmbient
                NumberAnimation { to: 0.2; duration: 1200 } NumberAnimation { to: 1; duration: 1200 } } }
        Timer {
            interval: 60; running: cat.visible && (cat.chasing || Theme.desktopAmbient); repeat: true
            onTriggered: {
                let tx = cat.chasing ? Pointer.x - 22 : 60
                let ty = cat.chasing ? Pointer.y + 12 : pets.dockTop - 40
                const dx = tx - cat.x, dy = ty - cat.y
                const d = Math.hypot(dx, dy)
                if (d < 30) return
                const sp = cat.chasing ? 7 : 3
                cat.x += dx / d * sp; cat.y += dy / d * sp
                cat.facingLeft = dx < 0
            }
        }
    }

    // ── Butterflies: now and then one flutters across ────────────────────
    Item {
        id: fly
        visible: pets.on("butterfly")
        width: 36; height: 36
        x: -60; y: 300
        property real t: 0
        property real baseY: 300
        Emoji { anchors.centerIn: parent; text: "🦋"; font.pixelSize: 28
            transform: Scale { origin.x: 18; xScale: 0.55 + 0.45 * Math.abs(Math.sin(fly.t * 18)) } }
        SequentialAnimation {
            loops: Animation.Infinite
            running: fly.visible && Theme.desktopAmbient
            PauseAnimation { duration: 25000 }
            ScriptAction { script: fly.baseY = pets.rnd(160, pets.sh - 300) }
            NumberAnimation { target: fly; property: "t"; from: 0; to: 1; duration: 14000 }
        }
        onTChanged: { x = -60 + t * (pets.sw + 120); y = baseY + Math.sin(t * 14) * 60 + Math.sin(t * 5) * 40 }
    }

    // ── Climber: a bubble-blob that scales the screen edge, then falls ───
    Item {
        id: blob
        visible: pets.on("climber")
        width: 34; height: 34
        x: pets.sw - 36; y: pets.dockTop - 34
        property string state2: "walk"
        property real squash: 1
        Image { anchors.fill: parent; source: "../assets/bubble.svg"; sourceSize: Qt.size(68, 68)
            transform: Scale { origin.x: 17; origin.y: 34; yScale: blob.squash; xScale: 2 - blob.squash } }
        Row { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; spacing: 6
            Repeater { model: 2; Rectangle { width: 5; height: 7; radius: 2.5; color: "#0A2540" } } }
        SequentialAnimation {
            loops: Animation.Infinite
            running: blob.visible && Theme.desktopAmbient
            PauseAnimation { duration: 15000 }
            // climb the right edge
            ScriptAction { script: { blob.x = pets.sw - 36 } }
            NumberAnimation { target: blob; property: "y"; to: pets.sh * 0.3; duration: 14000; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 2500 }
            // lose grip, fall, bounce on the dock
            NumberAnimation { target: blob; property: "y"; to: pets.dockTop - 34; duration: 900; easing.type: Easing.OutBounce }
            NumberAnimation { target: blob; property: "squash"; to: 0.6; duration: 90 }
            NumberAnimation { target: blob; property: "squash"; to: 1; duration: 500; easing.type: Easing.OutElastic }
            // stroll left along the dock and back
            NumberAnimation { target: blob; property: "x"; to: pets.sw * 0.62; duration: 9000; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 3000 }
            NumberAnimation { target: blob; property: "x"; to: pets.sw - 36; duration: 8000; easing.type: Easing.InOutSine }
        }
    }
}
