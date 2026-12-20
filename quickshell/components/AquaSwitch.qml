import QtQuick
import qs.core

// A glossy pill switch: a glass track that fills with aqua, and a pearl
// knob that slides across with a little spring.
Item {
    id: sw
    property bool checked: false
    property color onColor: Theme.aqua
    signal toggled()
    implicitWidth: 52; implicitHeight: 28
    Rectangle {
        anchors.fill: parent; radius: Theme.r(height / 2)
        gradient: Gradient {
            GradientStop { position: 0; color: sw.checked ? Qt.lighter(sw.onColor, 1.3) : Qt.rgba(0, 0.1, 0.25, 0.35) }
            GradientStop { position: 1; color: sw.checked ? Qt.darker(sw.onColor, 1.25) : Qt.rgba(1, 1, 1, 0.14) }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, sw.checked ? 0.9 : 0.4)
        Behavior on border.color { ColorAnimation { duration: Theme.fast } }
        Rectangle {   // gloss
            x: 3; y: 2; width: parent.width - 6; height: parent.height * 0.42; radius: Theme.r(height / 2)
            color: Qt.rgba(1, 1, 1, 0.28)
        }
    }
    Rectangle {
        id: knob
        width: sw.height - 4; height: width; radius: Theme.r(width / 2)
        y: 2; x: sw.checked ? sw.width - width - 2 : 2
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
        gradient: Gradient { GradientStop { position: 0; color: "#FFFFFF" } GradientStop { position: 1; color: "#CFE6F5" } }
        border.width: 1; border.color: Qt.rgba(0.2, 0.4, 0.6, 0.4)
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sound.play("toggle", 0.5); sw.toggled() } }
}
