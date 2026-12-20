import QtQuick
import QtQuick.Effects
import qs.core

// The AQUA glass slab. Layers, bottom to top:
//   soft drop shadow -> tinted translucent body (vertical gradient) ->
//   inner aqua glow at the bottom edge -> the big "gloss" reflection on the
//   top half -> a crisp white rim + a faint inner rim.
// Background blur is done by the compositor (BackgroundEffect on the
// window), so this only paints what sits *on* the frosted area.
Item {
    id: g
    property real radius: Theme.radiusL
    property color tint: Theme.glassFill
    property color tintBottom: Theme.alpha(Theme.ocean, 0.22 + (1 - Theme.clarity) * 0.15)
    property real glossStrength: 1.0
    property bool shadow: true
    property bool deep: false              // darker glass for dense content
    property alias body: bodyRect
    default property alias content: inner.data

    RectangularShadow {
        anchors.fill: bodyRect
        visible: g.shadow
        radius: g.radius
        blur: 28
        spread: -2
        offset: Qt.vector2d(0, 8)
        color: Theme.glassShadow
    }

    Rectangle {
        id: bodyRect
        anchors.fill: parent
        radius: g.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: g.deep ? Theme.alpha(Theme.deep, 0.55) : Qt.lighter(g.tint, 1 + 0.25 * Theme.glassGradient) }
            GradientStop { position: 0.5; color: g.deep ? Theme.alpha(Theme.abyss, 0.62) : g.tint }
            GradientStop { position: 1.0; color: g.deep ? Theme.alpha(Theme.abyss, 0.72) : g.tintBottom }
        }
        border.width: 1
        border.color: Theme.glassStroke

        // bottom inner glow (light refracting up through the glass)
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
            height: Math.min(parent.height * 0.45, 60)
            radius: g.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: Theme.alpha(Theme.accent, (g.deep ? 0.22 : 0.30) * Theme.glassGlow) }
            }
        }
        // the gloss: a bright reflection over the top half
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
            height: Math.min(parent.height * 0.5, 120)
            radius: Math.max(0, g.radius - 2)
            opacity: g.glossStrength * Theme.glassGloss
            visible: opacity > 0
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, g.deep ? 0.22 : 0.55) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, g.deep ? 0.06 : 0.14) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
        // inner rim
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, g.radius - 1)
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.18 * Theme.glassRim)
        }
    }

    Item { id: inner; anchors.fill: parent }
}
