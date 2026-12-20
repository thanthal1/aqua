import QtQuick
import qs.core

// A small glossy capsule toggle.
Rectangle {
    id: pill
    property bool on: false
    property string text: ""
    signal clicked()
    implicitWidth: pl.implicitWidth + 20; implicitHeight: 26; radius: Theme.r(13)
    gradient: Gradient {
        GradientStop { position: 0; color: pill.on ? Qt.lighter(Theme.accent, 1.35) : Qt.rgba(1, 1, 1, 0.16) }
        GradientStop { position: 0.5; color: pill.on ? Theme.accent : Qt.rgba(1, 1, 1, 0.06) }
        GradientStop { position: 1; color: pill.on ? Theme.ocean : Qt.rgba(1, 1, 1, 0.1) }
    }
    border.width: 1; border.color: Qt.rgba(1, 1, 1, pill.on ? 0.9 : 0.35)
    Label { id: pl; anchors.centerIn: parent; text: pill.text; size: 11 }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sound.play("toggle"); pill.clicked() } }
}
