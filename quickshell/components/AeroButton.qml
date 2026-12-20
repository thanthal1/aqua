import QtQuick
import QtQuick.Effects
import qs.core

// A glossy white pill/disc button sunk into a socket in the plastic —
// the transport keys of an Aero-era player. Presses in, glows on hover.
Item {
    id: b
    property string glyph: ""
    property real glyphSize: Math.min(width, height) * 0.42
    property color glyphColor: "#1A73D0"
    property bool round: true
    property bool lit: false           // e.g. the play key while playing
    property string sound: "toggle"
    signal clicked()
    width: 40; height: 40

    readonly property bool down: ma.pressed
    readonly property bool hovered: ma.containsMouse
    // socket
    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: Theme.r(b.round ? width / 2 : height / 2)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0.12, 0.35, 0.55) }
            GradientStop { position: 1.0; color: Qt.rgba(0.75, 0.93, 1, 0.55) }
        }
    }
    Item {
        id: key
        anchors.fill: parent
        transform: Translate { y: b.down ? 1.5 : 0 }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0.1, 0.35, 0.6); shadowBlur: 0.35; shadowVerticalOffset: b.down ? 0.5 : 2 }
        Rectangle {
            anchors.fill: parent
            radius: Theme.r(b.round ? width / 2 : height / 2)
            border.width: 1; border.color: Qt.rgba(0.45, 0.70, 0.90, 0.9)
            gradient: Gradient {
                GradientStop { position: 0.0; color: b.down ? "#D8ECFA" : "#FFFFFF" }
                GradientStop { position: 0.48; color: b.down ? "#C4E0F4" : "#EAF7FF" }
                GradientStop { position: 0.52; color: b.down ? "#A9D2EE" : "#C9E7FA" }
                GradientStop { position: 1.0; color: b.down ? "#C9E6F8" : "#E6F7FF" }
            }
        }
        // hover sheen
        Rectangle {
            anchors.fill: parent
            radius: Theme.r(b.round ? width / 2 : height / 2)
            color: Theme.accent
            opacity: ma.containsMouse && !b.down ? 0.16 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        // top gloss
        Rectangle {
            x: parent.width * 0.14; y: parent.height * 0.06
            width: parent.width * 0.72; height: parent.height * 0.42
            radius: Theme.r(height / 2)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.95) * Theme.glassGloss) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.1) * Theme.glassGloss) }
            }
        }
        Glyph {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            text: b.glyph; size: b.glyphSize
            color: b.lit ? Theme.accent : b.glyphColor
            style: Text.Raised; styleColor: Qt.rgba(1, 1, 1, 0.9)
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { if (b.sound) Sound.play(b.sound, 0.5); b.clicked() }
    }
}
