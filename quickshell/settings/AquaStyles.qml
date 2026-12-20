import QtQuick
import qs.core
import qs.services
import qs.components

// The Aqua look's palettes as glossy gradient chips. One is picked.
Row {
    id: c
    property string value: "sky"
    property bool compact: false
    signal picked(string v)
    spacing: compact ? 5 : 8
    Repeater {
        model: WindowRules.styleIds
        Item {
            id: chip
            required property string modelData
            readonly property var st: WindowRules.styles[modelData]
            readonly property bool on: c.value === modelData
            width: c.compact ? 30 : 74; height: c.compact ? 22 : 46
            Rectangle {
                id: body
                anchors.fill: parent; radius: Theme.r(c.compact ? 11 : 14)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: chip.st.a }
                    GradientStop { position: 1; color: chip.st.b }
                }
                border.width: chip.on ? 2.5 : 1
                border.color: chip.on ? "white" : Qt.rgba(1, 1, 1, 0.5)
                scale: ma.pressed ? 0.94 : ma.containsMouse ? 1.05 : 1
                Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutBack } }
                // gloss
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: parent.height * 0.48; radius: parent.radius - 2
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.75) * Theme.glassGloss) }
                        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.08) * Theme.glassGloss) }
                    }
                }
                Label {
                    visible: !c.compact
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                    text: chip.st.name; size: 11; font.weight: Font.Bold
                    color: "#0B3550"
                }
            }
            // the glow this palette gives windows
            Rectangle {
                visible: chip.on
                anchors.centerIn: body; z: -1
                width: body.width + 10; height: body.height + 10; radius: body.radius + 5
                color: "transparent"; border.width: 3; border.color: Qt.rgba(1, 1, 1, 0.0)
                Rectangle { anchors.fill: parent; radius: parent.radius; color: chip.st.glow; opacity: 0.45 }
            }
            MouseArea {
                id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { Sound.play("toggle"); c.picked(chip.modelData) }
            }
        }
    }
}
