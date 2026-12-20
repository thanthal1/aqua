import QtQuick
import qs.core

// A glossy capsule button with a glyph, for the Studio and dialogs.
// `primary` = lit aqua, `danger` = coral text.
Rectangle {
    id: b
    property string glyph: ""
    property string text: ""
    property bool primary: false
    property bool danger: false
    signal clicked()
    implicitWidth: row.implicitWidth + 28
    implicitHeight: 34
    radius: Theme.r(height / 2)
    opacity: enabled ? 1 : 0.45
    readonly property bool hot: ma.containsMouse && enabled
    gradient: Gradient {
        GradientStop { position: 0; color: b.primary ? Qt.lighter(Theme.aqua, b.hot ? 1.45 : 1.3) : Qt.rgba(1, 1, 1, b.hot ? 0.34 : 0.22) }
        GradientStop { position: 0.5; color: b.primary ? Theme.aqua : Qt.rgba(1, 1, 1, b.hot ? 0.16 : 0.08) }
        GradientStop { position: 1; color: b.primary ? Theme.ocean : Qt.rgba(1, 1, 1, 0.14) }
    }
    border.width: 1; border.color: Qt.rgba(1, 1, 1, b.primary ? 0.95 : 0.45)
    scale: ma.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    // top gloss
    Rectangle {
        x: 3; y: 2; width: parent.width - 6; height: parent.height * 0.45; radius: Theme.r(height / 2)
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.45) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.02) * Theme.glassGloss) } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Glyph { visible: b.glyph !== ""; text: b.glyph; size: 14; anchors.verticalCenter: parent.verticalCenter
            color: b.danger ? Theme.coral : Theme.text }
        Label { text: b.text; size: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter
            color: b.danger ? Theme.coral : Theme.text }
    }
    MouseArea {
        id: ma
        anchors.fill: parent; hoverEnabled: true
        cursorShape: b.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (b.enabled) { Sound.play("toggle", 0.5); b.clicked() }
    }
}
