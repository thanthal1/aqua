import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components

// A selectable audio device row (radio-style).
Rectangle {
    id: dc
    property var node
    property bool current: false
    property string glyph: "󰓃"
    signal picked()
    height: 42; radius: Theme.r(21)
    color: current ? Theme.alpha(Theme.accent, 0.45) : Qt.rgba(1, 1, 1, ma.containsMouse ? 0.18 : 0.08)
    border.width: 1; border.color: Qt.rgba(1, 1, 1, current ? 0.8 : 0.25)
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
        Glyph { text: dc.glyph; size: 16 }
        Label { text: Audio.label(dc.node); size: 13; elide: Text.ElideRight; Layout.fillWidth: true }
        Glyph { visible: dc.current; text: "󰄬"; size: 16; color: Theme.lime }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: if (!dc.current) { Sound.play("toggle", 0.5); dc.picked() } }
}
