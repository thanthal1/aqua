import QtQuick
import qs.core

// A tiny glowing status LED set into the plastic.
Item {
    id: led
    property color color: "#5CFF6A"
    property bool on: true
    property bool blink: false
    width: 9; height: 9
    Loop { id: pulse; on: led.on && led.blink && Theme.desktopAmbient && led.visible; period: 1300 }
    readonly property real level: !on ? 0.18 : blink ? 1 - 0.75 * pulse.wave : 1
    Rectangle {   // halo
        anchors.centerIn: parent
        width: parent.width * 3.2; height: width; radius: Theme.r(width / 2)
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.alpha(led.color, 0.35 * led.level) }
            GradientStop { position: 1; color: "transparent" }
        }
        rotation: 90
        opacity: led.level
    }
    Rectangle {   // socket
        anchors.centerIn: parent
        width: parent.width + 3; height: width; radius: Theme.r(width / 2)
        color: Qt.rgba(0, 0.1, 0.3, 0.5)
    }
    Rectangle {   // lens
        anchors.fill: parent
        radius: Theme.r(width / 2)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(led.color, 1.0 + 0.6 * led.level) }
            GradientStop { position: 1; color: Qt.darker(led.color, 2.6 - 1.4 * led.level) }
        }
        Rectangle { x: parent.width * 0.22; y: parent.height * 0.12; width: parent.width * 0.4; height: width; radius: Theme.r(width / 2); color: Qt.rgba(1, 1, 1, 0.85) }
    }
}
