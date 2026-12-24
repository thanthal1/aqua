import QtQuick
import QtQuick.Shapes
import qs.core

// A glossy cartoon fish (used by the aquarium gadget and the desktop pets).
Item {
    id: f
    property color c1: Theme.sunGold
    property color c2: "#FF6A3D"
    property bool facingLeft: false
    property real wag: 0
    property bool sad: false
    width: 60; height: 34

    SequentialAnimation on wag {
        running: Theme.desktopAmbient; loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 260; easing.type: Easing.InOutSine }
        NumberAnimation { to: -1; duration: 260; easing.type: Easing.InOutSine }
    }
    transform: Scale { origin.x: f.width / 2; xScale: f.facingLeft ? -1 : 1 }

    // tail
    Shape {
        x: 0; y: 0; width: f.width * 0.35; height: f.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1; strokeColor: Qt.rgba(1, 1, 1, 0.7)
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: f.width * 0.35; y2: 0
                GradientStop { position: 0; color: f.c2 } GradientStop { position: 1; color: f.c1 } }
            startX: f.width * 0.33; startY: f.height * 0.5
            PathLine { x: 0; y: f.height * (0.08 + 0.1 * f.wag) }
            PathQuad { x: 0; y: f.height * (0.92 + 0.1 * f.wag); controlX: f.width * 0.12; controlY: f.height * 0.5 }
            PathLine { x: f.width * 0.33; y: f.height * 0.5 }
        }
    }
    // body
    Rectangle {
        x: f.width * 0.22; y: f.height * 0.08
        width: f.width * 0.76; height: f.height * 0.84
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(f.c1, 1.3) }
            GradientStop { position: 0.55; color: f.c1 }
            GradientStop { position: 1; color: f.c2 }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
        // stripe
        Rectangle { x: parent.width * 0.38; y: 2; width: parent.width * 0.1; height: parent.height - 4; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.55) }
        // gloss
        Rectangle {
            x: parent.width * 0.15; y: 2
            width: parent.width * 0.7; height: parent.height * 0.4; radius: height / 2
            gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.8) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) } }
        }
        // eye
        Rectangle {
            x: parent.width * 0.7; y: parent.height * 0.25
            width: parent.height * 0.32; height: width; radius: width / 2
            color: "white"
            Rectangle { anchors.centerIn: parent; anchors.horizontalCenterOffset: 1; width: parent.width * 0.55; height: f.sad ? width * 0.4 : width; radius: width / 2; color: "#0A2540" }
        }
    }
}
