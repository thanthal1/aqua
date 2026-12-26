import QtQuick
import Quickshell.Services.UPower
import qs.core
import qs.components

// A glass capsule with liquid inside: green-lime when full, aqua mid,
// coral when low; bubbles rise in it while charging.
Item {
    id: b
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev ? dev.percentage : 0
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged)
    implicitWidth: 58; implicitHeight: 26

    Rectangle {
        id: shell
        anchors.fill: parent
        anchors.rightMargin: 4
        radius: Theme.r(13)
        color: Qt.rgba(0, 0.15, 0.3, 0.35)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
        clip: true
        Rectangle {
            id: liquid
            x: 2; y: 2; height: parent.height - 4; radius: Theme.r(11)
            width: Math.max(height, (parent.width - 4) * b.pct)
            Behavior on width { NumberAnimation { duration: Theme.slow } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: b.pct < 0.2 ? "#FF9A8A" : Theme.mix(Theme.lime, Theme.mint, 0.3) }
                GradientStop { position: 1; color: b.pct < 0.2 ? "#F05A48" : b.pct < 0.5 ? Theme.accent : Theme.lime }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                height: parent.height / 2; radius: Theme.r(6); color: Qt.rgba(1, 1, 1, 0.45)
            }
            // charging bubbles, none once it's full
            Repeater {
                model: b.charging && b.dev.state === UPowerDeviceState.Charging && Theme.animate ? 4 : 0
                Rectangle {
                    required property int index
                    width: 4; height: 4; radius: Theme.r(2)
                    color: Qt.rgba(1, 1, 1, 0.85)
                    x: 6 + index * (liquid.width - 12) / 4
                    readonly property real rise: Ui.barBeat * 1000 / (1300 + index * 260) % 1
                    y: liquid.height - (liquid.height + 4) * rise
                }
            }
        }
        Label {
            anchors.centerIn: parent
            text: (b.charging ? "󱐋" : "") + Math.round(b.pct * 100)
            size: 11; font.weight: Font.Bold
        }
    }
    Rectangle {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 4; height: 10; radius: Theme.r(2); color: Qt.rgba(1, 1, 1, 0.7)
    }
}
