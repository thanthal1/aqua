import QtQuick
import qs.core

// A small round glossy key holding one glyph (icon pickers, row tools).
Rectangle {
    id: k
    property string glyph: ""
    property bool on: false
    property bool danger: false
    signal clicked()
    width: 28; height: 28; radius: Theme.r(14)
    opacity: enabled ? 1 : 0.35
    gradient: Gradient {
        GradientStop { position: 0; color: k.on ? Qt.lighter(Theme.aqua, 1.3) : Qt.rgba(1, 1, 1, ma.containsMouse ? 0.36 : 0.2) }
        GradientStop { position: 1; color: k.on ? Theme.ocean : Qt.rgba(1, 1, 1, 0.06) }
    }
    border.width: 1; border.color: Qt.rgba(1, 1, 1, k.on ? 0.95 : 0.4)
    Glyph { anchors.centerIn: parent; text: k.glyph; size: 13; color: k.danger ? Theme.coral : Theme.text }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: if (k.enabled) { Sound.play("toggle", 0.4); k.clicked() } }
}
