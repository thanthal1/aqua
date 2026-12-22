import QtQuick
import qs.core
import qs.components

// A tiny glossy tray icon with an optional notification badge.
Item {
    id: s
    property string glyph: ""
    property string tip: ""
    property int badge: 0
    property bool on: false                 // a toggle that's on: tinted with onColor
    property color onColor: Theme.lime
    signal clicked()
    signal wheel(bool up)
    signal rightClicked()
    implicitWidth: 30; implicitHeight: 30

    Rectangle {
        anchors.fill: parent; radius: Theme.r(15)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (ma.containsMouse ? 0.55 : 0.28) * Theme.glassGloss) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, (0.08) * Theme.glassGloss) }
            GradientStop { position: 1; color: s.on ? Theme.alpha(s.onColor, ma.containsMouse ? 0.95 : 0.8) : Theme.alpha(Theme.accent, ma.containsMouse ? 0.55 : 0.25) }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.55)
        scale: ma.pressed ? 0.9 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.25 } }
    }
    Glyph { anchors.centerIn: parent; text: s.glyph; size: 15 }
    Rectangle {
        visible: s.badge > 0
        anchors { right: parent.right; top: parent.top; margins: -3 }
        width: Math.max(16, bl.implicitWidth + 8); height: 16; radius: Theme.r(8)
        gradient: Gradient {
            GradientStop { position: 0; color: "#FFB0A0" }
            GradientStop { position: 1; color: "#F05A48" }
        }
        border.width: 1; border.color: "white"
        Label { id: bl; anchors.centerIn: parent; text: s.badge > 9 ? "9+" : s.badge; size: 9; font.weight: Font.Bold }
    }
    // tooltip bubble
    Rectangle {
        visible: ma.containsMouse && s.tip.length > 0
        // under the orb, or over it when the bar is at the bottom
        anchors.top: Ui.barBottom ? undefined : parent.bottom; anchors.topMargin: 10
        anchors.bottom: Ui.barBottom ? parent.top : undefined; anchors.bottomMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        width: tl.implicitWidth + 16; height: 22; radius: Theme.r(11)
        color: Theme.alpha(Theme.abyss, 0.8)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
        Label { id: tl; anchors.centerIn: parent; text: s.tip; size: 11 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => { Sound.play("toggle", 0.6); if (m.button === Qt.RightButton) s.rightClicked(); else s.clicked() }
        onWheel: w => s.wheel(w.angleDelta.y > 0)
    }
}
