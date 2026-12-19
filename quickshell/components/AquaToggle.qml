import QtQuick
import qs.core

// A big glass toggle tile for the Control Center: glows aqua when on.
Item {
    id: tg
    property string glyph: ""
    property string label: ""
    property string sublabel: ""
    property bool checked: false
    property color onColor: Theme.accent
    signal toggled()
    signal pressAndHold()
    implicitHeight: 64

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 20
        scale: ma.pressed ? 0.95 : 1
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.25 } }
        gradient: Gradient {
            GradientStop { position: 0; color: tg.checked ? Qt.lighter(tg.onColor, 1.3) : Qt.rgba(1, 1, 1, 0.22) }
            GradientStop { position: 0.5; color: tg.checked ? tg.onColor : Qt.rgba(1, 1, 1, 0.10) }
            GradientStop { position: 1; color: tg.checked ? Theme.mix(tg.onColor, Theme.ocean, 0.6) : Qt.rgba(0.6, 0.85, 1, 0.12) }
        }
        border.width: 1
        border.color: tg.checked ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.35)
        Behavior on border.color { ColorAnimation { duration: Theme.normal } }
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
            height: parent.height * 0.48; radius: 18
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, tg.checked ? 0.6 : 0.3) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.02) }
            }
        }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Glyph { text: tg.glyph; size: 22; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Label { text: tg.label; size: 13; font.weight: Font.DemiBold; width: bg.width - 70 }
                Label { text: tg.sublabel; size: 11; color: Theme.textDim; visible: text.length > 0; width: bg.width - 70 }
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { Sound.play("toggle"); tg.toggled() }
        onPressAndHold: tg.pressAndHold()
    }
}
