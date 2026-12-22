import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// Volume / brightness OSD: a glass bubble rising from the dock with a
// liquid level inside it.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    visible: (Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]) && bubble.opacity > 0.01

    WlrLayershell.namespace: "aqua-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true }
    margins { bottom: 130 }
    implicitWidth: 220; implicitHeight: 220
    color: "transparent"
    mask: Region {}
    BackgroundEffect.blurRegion: Region { x: bubble.x; y: bubble.y; width: bubble.width; height: bubble.height; radius: Theme.r(bubble.width / 2) }

    readonly property bool keys: Ui.osd === "keys"       // a layout switch, Caps Lock
    readonly property bool aqua: Ui.osd === "aqua" || keys
    readonly property real level: aqua ? (Ui.osdOn ? 0.78 : 0.1) : Ui.osd === "brightness" ? Brightness.value : Math.min(1, Audio.volume)
    readonly property string glyph: keys ? Ui.osdGlyph : aqua ? "󰖌" : Ui.osd === "brightness" ? "󰃠" : Audio.glyph

    Connections { target: Ui; function onOsdChanged() { if (Ui.osd) hide.restart() } }
    Connections { target: Audio; function onChanged() { if (Ui.osd === "volume") hide.restart() } }
    Timer { id: hide; interval: 1600; onTriggered: Ui.osd = "" }

    Item {
        id: bubble
        width: 170; height: 170
        anchors.centerIn: parent
        opacity: Ui.osd ? 1 : 0
        scale: Ui.osd ? 1 : 0.5
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack; easing.overshoot: 2 } }

        Rectangle {
            id: globe
            anchors.fill: parent
            radius: Theme.r(width / 2)
            color: Qt.rgba(0.85, 0.96, 1, 0.22)
            border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.85)
            // liquid
            Item {
                anchors.fill: parent
                Rectangle {
                    id: water
                    width: parent.width * 1.6; height: parent.height * 1.2
                    x: -parent.width * 0.3
                    y: parent.height * (1 - w.level)
                    Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
                    radius: Theme.r(width * 0.42)
                    rotation: 0
                    gradient: Gradient {
                        GradientStop { position: 0; color: Ui.osd === "brightness" ? Theme.sunGold : Theme.mix(Theme.accent, Theme.ice, 0.3) }
                        GradientStop { position: 0.3; color: Ui.osd === "brightness" ? "#FFB648" : Theme.accent }
                        GradientStop { position: 1; color: Ui.osd === "brightness" ? "#E07A20" : Theme.ocean }
                    }
                    SequentialAnimation on rotation {
                        running: bubble.opacity > 0 && Theme.animate; loops: Animation.Infinite
                        NumberAnimation { to: 6; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: -6; duration: 900; easing.type: Easing.InOutSine }
                    }
                }
            }
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: circleMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }
        Item {
            id: circleMask
            anchors.fill: parent
            layer.enabled: true
            visible: false
            Rectangle { anchors.fill: parent; radius: Theme.r(width / 2); color: "black" }
        }
        // gloss
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10; width: parent.width * 0.7; height: parent.height * 0.38; radius: Theme.r(height / 2)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.85) * Theme.glassGloss) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.02) * Theme.glassGloss) }
            }
        }
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 8
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: w.glyph; size: 44 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; visible: !w.aqua; text: Math.round(w.level * 100); display: true; size: 26; font.weight: Font.Bold }
            // the Aqua look: on/off, and which app
            Label { anchors.horizontalCenter: parent.horizontalCenter; visible: w.aqua; text: w.keys ? Ui.osdText : Ui.osdOn ? "Aqua on" : "Aqua off"; display: true; size: 20; font.weight: Font.Bold }
            Label { anchors.horizontalCenter: parent.horizontalCenter; visible: w.aqua; text: w.keys ? Ui.osdSub : Ui.osdText; size: 12
                    width: Math.min(implicitWidth, 130); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
        }
    }
}
