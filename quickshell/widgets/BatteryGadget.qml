import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components
import Quickshell.Services.UPower

// A glass battery cell: translucent moulded plastic with the charge as
// glowing liquid inside (lime when full, coral when low), bubbles rising
// while it charges, and a little LCD label on the front.
Gadget {
    id: g
    name: "battery"
    width: 112; height: 206
    glass: false
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev && dev.isLaptopBattery
    readonly property real pct: present ? dev.percentage : 1
    readonly property bool charging: present && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
    readonly property color liquid: pct < 0.2 ? Theme.coral : pct < 0.5 ? Theme.sunGold : Theme.lime
    visible: (preview || Ui.gadgets) && present

    // the charge, seen through the plastic
    Item {
        id: inside
        x: 10; y: 24; width: g.width - 20; height: g.height - 34
        clip: true
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: parent.height * g.pct
            radius: Theme.r(18)
            Behavior on height { NumberAnimation { duration: 1200; easing.type: Easing.OutCubic } }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(g.liquid, 1.3) }
                GradientStop { position: 1; color: Theme.mix(g.liquid, Theme.accent, 0.5) }
            }
            Rectangle { width: parent.width; height: 6; radius: Theme.r(3); color: Qt.rgba(1, 1, 1, 0.7) }
        }
        Repeater {
            model: g.charging && Theme.animate ? 7 : 0
            Image {
                required property int index
                source: "../assets/bubble.svg"; sourceSize: Qt.size(24, 24)
                width: 5 + (index % 3) * 3; height: width
                x: 8 + (index * 23) % (inside.width - 16)
                NumberAnimation on y { from: inside.height; to: inside.height * (1 - g.pct); duration: 1800 + index * 330; loops: Animation.Infinite; running: Theme.desktopAmbient }
            }
        }
    }
    AeroBody {
        anchors.fill: parent
        kind: "cell"
        color: Qt.rgba(0.35, 0.78, 0.95, 0.42)
        light: Qt.rgba(0.85, 0.97, 1, 0.55)
        shade: Qt.rgba(0.02, 0.30, 0.55, 0.55)
        specularHeight: 0.3; specularInset: 0.14
        // a pale stripe down the side, like a reflection in a glass cylinder
        Rectangle { x: parent.width * 0.16; y: 30; width: 7; height: parent.height - 54; radius: Theme.r(3.5); color: Qt.rgba(1, 1, 1, 0.38) }
        AeroLcd {
            id: lcd
            x: 12; y: parent.height * 0.38; width: parent.width - 24; height: 60
            bezel: 5; radius: Theme.r(10); cell: 1.4; pad: 5
            LcdText { col: Math.floor((lcd.cols - dotsWide) / 2); row: 0; px: 2; text: Math.round(g.pct * 100) + "%" }
            LcdText { col: Math.floor((lcd.cols - dotsWide) / 2); row: 16; level: 0.7; text: g.charging ? "CHARGE" : "BATT" }
        }
        AeroLed { x: (parent.width - 9) / 2; y: parent.height - 24; color: g.charging ? Theme.sunGold : g.pct < 0.2 ? Theme.coral : "#5CFF6A"; blink: g.charging || g.pct < 0.2 }
    }
}
