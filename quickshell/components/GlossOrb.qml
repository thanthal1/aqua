import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.core

// A glossy sphere button — the AQUA signature. Body gradient, a refracted
// glow pooling at the bottom, the curved top reflection, a white rim, and a
// halo that blooms on hover. Squashes on press, springs back on release.
Item {
    id: orb
    property color color: Theme.accent
    property color color2: Theme.ocean
    property string glyph: ""
    property string image: ""         // a picture inside the glass (a profile picture)
    property real glyphSize: width * 0.46
    property color glyphColor: "white"
    property bool hovered: mouse.containsMouse
    property bool active: false
    property bool halo: true
    property alias mouseArea: mouse
    property string sound: "bubble"
    signal clicked(var mouse)
    signal rightClicked()
    default property alias content: face.data

    implicitWidth: 36; implicitHeight: 36

    // halo
    Rectangle {
        anchors.centerIn: parent
        width: parent.width * 1.55; height: width; radius: Theme.r(width / 2)
        visible: orb.halo
        opacity: (orb.hovered ? 0.9 : orb.active ? 0.6 : 0)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.alpha(orb.color, 0.0) }
        }
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 24 }
        Rectangle { anchors.centerIn: parent; width: parent.width * 0.7; height: width; radius: Theme.r(width / 2); color: Theme.alpha(orb.color, 0.75) }
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
    }

    Item {
        id: face
        anchors.fill: parent
        scale: mouse.pressed ? 0.88 : orb.hovered ? 1.08 : 1.0
        Behavior on scale { SpringAnimation { spring: 4; damping: 0.22; epsilon: 0.005 } }

        // body
        Rectangle {
            id: body
            anchors.fill: parent
            radius: Theme.r(width / 2)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.lighter(orb.color, 1.35) }
                GradientStop { position: 0.45; color: orb.color }
                GradientStop { position: 1.0; color: orb.color2 }
            }
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.75)
        }
        // the picture, inset a hair so the white rim still frames it
        ClippingRectangle {
            visible: orb.image !== ""
            anchors.fill: parent; anchors.margins: 1.5
            radius: Theme.r(width / 2)
            color: "transparent"
            Image {
                anchors.fill: parent
                source: orb.image
                sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
        }
        // refracted bottom glow: the orb's own circle, lit from below, so it
        // reaches the rim instead of floating as a pill inside it
        Rectangle {
            anchors.fill: parent
            radius: Theme.r(width / 2)
            opacity: orb.image ? 0.35 : 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: "transparent" }
                GradientStop { position: 1.0; color: Theme.alpha(Theme.mix(orb.color, Theme.lime, 0.45), 0.8) }
            }
        }
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 1
            text: orb.glyph
            visible: text.length > 0
            font.family: Theme.fontIcon
            font.pixelSize: orb.glyphSize
            color: orb.glyphColor
            style: Text.Raised
            styleColor: Theme.alpha(Theme.abyss, 0.55)
        }
        // top reflection: a cap that follows the curve, nearly rim to rim,
        // fading out completely so it has no lower edge
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.025
            width: parent.width * 0.9; height: parent.height * 0.62; radius: Theme.r(width / 2)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, (0.9) * Theme.glassGloss) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, (0.22) * Theme.glassGloss) }
                GradientStop { position: 0.8; color: Qt.rgba(1, 1, 1, (0.0) * Theme.glassGloss) }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: m => {
            if (m.button === Qt.RightButton) { orb.rightClicked(); return }
            if (orb.sound) Sound.play(orb.sound, 0.7)
            orb.clicked(m)
        }
    }
}
