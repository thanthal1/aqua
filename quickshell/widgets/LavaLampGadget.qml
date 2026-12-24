import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// Virtual lava lamp: metaball shader inside a glass lamp body.
Gadget {
    id: g
    name: "lavaLamp"
    width: 110; height: 250
    glass: false
    property real t: 0
    NumberAnimation on t { from: 0; to: 1000; duration: 1000000; loops: Animation.Infinite; running: Theme.desktopAmbient }
    // cap
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 50; height: 26; radius: Theme.r(10)
        gradient: Gradient { GradientStop { position: 0; color: "#E0F0F8" } GradientStop { position: 1; color: "#7AA0B8" } } }
    Item {
        id: lamp
        anchors.horizontalCenter: parent.horizontalCenter
        y: 22; width: 80; height: 170
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: lampMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        ShaderEffect {
            anchors.fill: parent
            property real time: g.t * 6
            property real aspect: width / height
            fragmentShader: Qt.resolvedUrl("shaders/lava.frag.qsb")
        }
    }
    Item { id: lampMask; anchors.fill: lamp; layer.enabled: true; visible: false
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { fillColor: "black"; strokeWidth: 0
                startX: 24; startY: 0
                PathLine { x: 56; y: 0 }
                PathQuad { x: 78; y: 150; controlX: 82; controlY: 70 }
                PathQuad { x: 2; y: 150; controlX: 40; controlY: 176 }
                PathQuad { x: 24; y: 0; controlX: -2; controlY: 70 } } } }
    Rectangle { x: lamp.x + 18; y: lamp.y + 12; width: 8; height: 110; radius: Theme.r(4); color: Qt.rgba(1, 1, 1, 0.4) }
    // base
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; width: 76; height: 60; radius: Theme.r(16)
        gradient: Gradient { GradientStop { position: 0; color: "#E0F0F8" } GradientStop { position: 0.5; color: "#8FB4CC" } GradientStop { position: 1; color: "#4F7590" } }
        Rectangle { x: 8; y: 6; width: parent.width - 16; height: 12; radius: Theme.r(6); color: Qt.rgba(1, 1, 1, 0.5) } }
}
