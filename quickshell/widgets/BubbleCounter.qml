import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// Bubble meter: a big glass bubble floating over a plastic base whose
// LCD counts every bubble you've ever popped. Click the bubble to pop one.
Gadget {
    id: g
    name: "bubbles"
    width: 160; height: 200
    glass: false
    Image {
        id: big
        x: 15; y: 0; width: 130; height: 130
        source: "../assets/bubble.svg"
        sourceSize: Qt.size(260, 260)
        SequentialAnimation on scale { running: Theme.desktopAmbient; loops: Animation.Infinite
            NumberAnimation { to: 1.05; duration: 1500; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.97; duration: 1500; easing.type: Easing.InOutSine } }
        SequentialAnimation on y { running: Theme.desktopAmbient; loops: Animation.Infinite
            NumberAnimation { to: -6; duration: 2100; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 2100; easing.type: Easing.InOutSine } }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { Stats.bubblesPopped += 1; Sound.play("bubble"); popAnim.restart() }
        }
    }
    SequentialAnimation { id: popAnim
        NumberAnimation { target: big; property: "scale"; to: 1.25; duration: 90 }
        NumberAnimation { target: big; property: "scale"; to: 1.0; duration: 400; easing.type: Easing.OutElastic } }
    AeroBody {
        x: 0; y: 128; width: g.width; height: 70
        kind: "dome"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.35)
        specularHeight: 0.4
        AeroLcd {
            id: lcd
            x: 14; y: 10; width: parent.width - 28; height: 52
            bezel: 5; radius: Theme.r(10); cell: 1.4; pad: 5
            LcdText { col: Math.max(0, Math.floor((lcd.cols - dotsWide) / 2)); row: 0; px: 2; text: String(Stats.bubblesPopped) }
            LcdText { col: Math.max(0, Math.floor((lcd.cols - dotsWide) / 2)); row: 16; level: 0.55; text: "POPPED" }
        }
    }
}
