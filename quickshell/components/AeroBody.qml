import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.core

// Moulded glossy plastic, the shell of every AQUA gadget (think 2006 MP3
// player). An organic silhouette (`kind`) filled with deep translucent
// colour, then lit like a real object:
//   soft drop shadow → body gradient → inner bevel (light top edge, dark
//   bottom edge) → light pooling in the belly → big specular lens across
//   the top → crisp outer rim.
// Children go on top of the plastic, positioned in the body's own box.
Item {
    id: body
    property string kind: "rounded"   // rounded | capsule | disc | pebble | dome | pod | tv | cell | pot
    property real radius: Theme.r(28)           // for rounded
    property color color: Theme.accent // the plastic
    property color shade: Qt.darker(color, 1.9)
    property color light: Qt.lighter(color, 1.55)
    property real gloss: 1.0
    property real specularHeight: 0.46 // fraction of the height the top lens covers
    property real specularInset: 0.06
    property bool shadow: true
    default property alias content: holder.data

    // ── silhouette, in real pixels so strokes stay even ──────────────────
    function p(x, y) { return (x * width).toFixed(1) + "," + (y * height).toFixed(1) }
    readonly property string svg: {
        const w = width, h = height
        if (w <= 0 || h <= 0) return ""
        switch (kind) {
        case "disc":
            return `M ${w / 2},0 A ${w / 2},${h / 2} 0 1 1 ${w / 2 - 0.01},0 Z`
        case "capsule": {
            const r = Math.min(w, h) / 2
            return `M ${r},0 L ${w - r},0 A ${r},${r} 0 0 1 ${w - r},${h} L ${r},${h} A ${r},${r} 0 0 1 ${r},0 Z`
        }
        case "pebble":   // shoulders up at the corners, a dip where a screen sits, a deep rounded belly
            return `M ${p(0.02, 0.56)} C ${p(0.0, 0.30)} ${p(0.05, 0.10)} ${p(0.19, 0.06)} `
                 + `C ${p(0.30, 0.03)} ${p(0.36, 0.13)} ${p(0.5, 0.13)} `
                 + `C ${p(0.64, 0.13)} ${p(0.70, 0.03)} ${p(0.81, 0.06)} `
                 + `C ${p(0.95, 0.10)} ${p(1.0, 0.30)} ${p(0.98, 0.56)} `
                 + `C ${p(0.96, 0.86)} ${p(0.80, 1.0)} ${p(0.5, 1.0)} `
                 + `C ${p(0.20, 1.0)} ${p(0.04, 0.86)} ${p(0.02, 0.56)} Z`
        case "dome":     // arched top, flat-ish base
            return `M ${p(0, 0.86)} L ${p(0, 0.44)} C ${p(0, 0.12)} ${p(0.24, 0)} ${p(0.5, 0)} `
                 + `C ${p(0.76, 0)} ${p(1, 0.12)} ${p(1, 0.44)} L ${p(1, 0.86)} `
                 + `Q ${p(1, 1)} ${p(0.9, 1)} L ${p(0.1, 1)} Q ${p(0, 1)} ${p(0, 0.86)} Z`
        case "pod":      // a wide lozenge, fatter in the middle
            return `M ${p(0.5, 0)} C ${p(0.86, 0)} ${p(1, 0.2)} ${p(1, 0.5)} `
                 + `C ${p(1, 0.8)} ${p(0.86, 1)} ${p(0.5, 1)} `
                 + `C ${p(0.14, 1)} ${p(0, 0.8)} ${p(0, 0.5)} `
                 + `C ${p(0, 0.2)} ${p(0.14, 0)} ${p(0.5, 0)} Z`
        case "tv":       // a CRT-ish body: gently bulging sides
            return `M ${p(0.12, 0)} Q ${p(0.5, -0.03)} ${p(0.88, 0)} Q ${p(1, 0.01)} ${p(1, 0.16)} `
                 + `Q ${p(1.02, 0.5)} ${p(1, 0.84)} Q ${p(1, 0.99)} ${p(0.88, 1)} `
                 + `Q ${p(0.5, 1.03)} ${p(0.12, 1)} Q ${p(0, 0.99)} ${p(0, 0.84)} `
                 + `Q ${p(-0.02, 0.5)} ${p(0, 0.16)} Q ${p(0, 0.01)} ${p(0.12, 0)} Z`
        case "pot":      // flower pot: wide mouth, tapering to a rounded foot
            return `M ${p(0.02, 0)} L ${p(0.98, 0)} Q ${p(1, 0)} ${p(0.995, 0.06)} L ${p(0.86, 0.86)} `
                 + `Q ${p(0.84, 1)} ${p(0.74, 1)} L ${p(0.26, 1)} Q ${p(0.16, 1)} ${p(0.14, 0.86)} `
                 + `L ${p(0.005, 0.06)} Q ${p(0, 0)} ${p(0.02, 0)} Z`
        case "cell": {   // a battery: capsule with a nub on top
            const r = w * 0.32, nw = w * 0.36, nh = h * 0.06
            return `M ${(w - nw) / 2},${nh} L ${(w - nw) / 2},${nh * 0.3} Q ${(w - nw) / 2},0 ${(w - nw) / 2 + 4},0 `
                 + `L ${(w + nw) / 2 - 4},0 Q ${(w + nw) / 2},0 ${(w + nw) / 2},${nh * 0.3} L ${(w + nw) / 2},${nh} `
                 + `L ${w - r},${nh} Q ${w},${nh} ${w},${nh + r} L ${w},${h - r} Q ${w},${h} ${w - r},${h} `
                 + `L ${r},${h} Q 0,${h} 0,${h - r} L 0,${nh + r} Q 0,${nh} ${r},${nh} Z`
        }
        default: {       // rounded rectangle
            const r = Math.min(radius, w / 2, h / 2)
            return `M ${r},0 L ${w - r},0 Q ${w},0 ${w},${r} L ${w},${h - r} Q ${w},${h} ${w - r},${h} `
                 + `L ${r},${h} Q 0,${h} 0,${h - r} L 0,${r} Q 0,0 ${r},0 Z`
        }
        }
    }

    component Silhouette: Shape {
        id: sil
        property color fill: "black"
        property color stroke: "transparent"
        property real strokeW: 0
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: sil.fill
            strokeColor: sil.stroke
            strokeWidth: sil.strokeW
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: body.svg }
        }
    }

    // drop shadow
    Silhouette {
        visible: body.shadow
        fill: Qt.rgba(0, 0.08, 0.2, 0.55)
        transform: Translate { y: 7 }
        layer.enabled: visible
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 28; autoPaddingEnabled: true }
    }

    // the plastic, clipped to the silhouette
    Item {
        id: plastic
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: body.light }
                GradientStop { position: 0.38; color: body.color }
                GradientStop { position: 0.80; color: Qt.darker(body.color, 1.35) }
                GradientStop { position: 1.0; color: body.shade }
            }
        }
        // light pooling inside the translucent belly
        Image {
            source: "../assets/glow.svg"
            width: parent.width * 0.9; height: parent.height * 0.55
            x: (parent.width - width) / 2; y: parent.height * 0.52
            sourceSize: Qt.size(128, 128)
            opacity: 0.35
        }
        // inner bevel: bright along the top edge, deep along the bottom
        Silhouette { fill: "transparent"; stroke: Qt.rgba(1, 1, 1, 0.45); strokeW: 7; transform: Translate { y: 2 } }
        Silhouette { fill: "transparent"; stroke: Theme.alpha(body.shade, 0.55); strokeW: 12; transform: Translate { y: -5 } }
        // bottom rim light (light bouncing back up through the plastic)
        Rectangle {
            width: parent.width * 0.62; height: Math.max(3, parent.height * 0.035)
            radius: Theme.r(height / 2)
            x: (parent.width - width) / 2; y: parent.height - height - parent.height * 0.05
            color: Qt.rgba(0.8, 0.97, 1, 0.35 * body.gloss)
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 0.6; blurMax: 12 }
        }
        // the big specular lens over the top
        Rectangle {
            x: parent.width * body.specularInset
            y: parent.height * 0.025
            width: parent.width * (1 - 2 * body.specularInset)
            height: parent.height * body.specularHeight
            radius: Theme.r(Math.min(width, height) / 2)
            opacity: body.gloss
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, (0.78) * Theme.glassGloss) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, (0.22) * Theme.glassGloss) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, (0.02) * Theme.glassGloss) }
            }
        }
    }
    Item {
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Silhouette { fill: "black" }
    }
    // crisp outer rim
    Silhouette { fill: "transparent"; stroke: Qt.rgba(1, 1, 1, 0.75); strokeW: 1.4 }

    Item { id: holder; anchors.fill: parent }
}
