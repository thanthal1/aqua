import QtQuick
import qs.core

// A liquid-filled glass tube slider with a glossy bead handle.
Item {
    id: s
    property real value: 0.5          // 0..1
    property string glyph: ""
    property color fill: Theme.accent
    // The wheel scrolls whatever page the slider sits on; it only changes
    // the value when a slider opts in (none do inside scrolling panels).
    property bool wheelAdjusts: false
    signal moved(real v)
    implicitHeight: 34

    Glyph { id: ic; text: s.glyph; size: 18; width: s.glyph ? 26 : 0; anchors.verticalCenter: parent.verticalCenter }
    Item {
        id: track
        anchors { left: ic.right; leftMargin: s.glyph ? 10 : 0; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 16
        Rectangle {
            anchors.fill: parent; radius: Theme.r(8)
            color: Qt.rgba(0.0, 0.15, 0.3, 0.35)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
        }
        Rectangle {
            id: liquid
            x: 2; y: 2; height: parent.height - 4; radius: Theme.r(6)
            width: Math.max(height, (parent.width - 4) * s.value)
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Theme.fast } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.mix(s.fill, Theme.lime, 0.5) }
                GradientStop { position: 1; color: s.fill }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                height: parent.height / 2; radius: Theme.r(4)
                color: Qt.rgba(1, 1, 1, 0.45)
            }
        }
        GlossOrb {
            width: 26; height: 26
            x: liquid.x + liquid.width - width / 2 - 2
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.ice; color2: Theme.sky
            halo: false; sound: ""
            mouseArea.enabled: false
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            function upd(m) { const v = Math.max(0, Math.min(1, (m.x - 8) / (track.width))); s.moved(v) }
            onPressed: m => upd(m)
            onPositionChanged: m => { if (pressed) upd(m) }
            onReleased: Sound.play("drop", 0.6)
            onWheel: w => {
                if (!s.wheelAdjusts) { w.accepted = false; return }
                s.moved(Math.max(0, Math.min(1, s.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
    }
}
