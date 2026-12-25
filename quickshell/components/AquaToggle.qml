import QtQuick
import qs.core

// A big glass toggle tile for the Control Center: glows aqua when on.
Item {
    id: tg
    property string glyph: ""
    property string label: ""
    property string sublabel: ""
    property string short: ""           // its name when there's only room for a word
    readonly property bool compact: width > 0 && width < 120    // a glyph over a short name
    property bool checked: false
    property color onColor: Theme.accent
    property bool expandable: false     // shows a › that opens a picker
    property bool expanded: false
    signal toggled()
    signal pressAndHold()
    signal expand()
    implicitHeight: 64

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: Theme.r(20)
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
            height: parent.height * 0.48; radius: Theme.r(18)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (tg.checked ? 0.6 : 0.3) * Theme.glassGloss) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.02) * Theme.glassGloss) }
            }
        }
        Column {
            visible: tg.compact
            anchors.centerIn: parent
            spacing: 3
            Glyph { text: tg.glyph; size: 22; anchors.horizontalCenter: parent.horizontalCenter }
            Label { text: tg.short || tg.label; size: 10; width: bg.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
        }
        Row {
            visible: !tg.compact
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Glyph { text: tg.glyph; size: 22; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Label { text: tg.label; size: 13; font.weight: Font.DemiBold; width: bg.width - (tg.expandable ? 104 : 70); elide: Text.ElideRight }
                Label { text: tg.sublabel; size: 11; color: Theme.textDim; visible: text.length > 0; width: bg.width - (tg.expandable ? 104 : 70); elide: Text.ElideRight }
            }
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.rightMargin: tg.expandable && !tg.compact ? 40 : 0
        cursorShape: Qt.PointingHandCursor
        onClicked: { Sound.play("toggle"); tg.toggled() }
        onPressAndHold: tg.pressAndHold()
    }

    // the › : its own hit area, split from the switch by a hairline
    Item {
        visible: tg.expandable && !tg.compact
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 40
        Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            width: 1; height: parent.height * 0.5; color: Qt.rgba(1, 1, 1, 0.45) }
        Rectangle {
            anchors.centerIn: parent; width: 28; height: 28; radius: Theme.r(14)
            color: chev.containsMouse || tg.expanded ? Qt.rgba(1, 1, 1, 0.28) : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.fast } }
        }
        Glyph {
            anchors.centerIn: parent
            text: "󰅂"; size: 18
            rotation: tg.expanded ? 90 : 0
            Behavior on rotation { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
        }
        MouseArea {
            id: chev
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { Sound.play("bubble", 0.6); tg.expand() }
        }
    }
}
