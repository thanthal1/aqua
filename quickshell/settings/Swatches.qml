import QtQuick
import qs.core

// Colour swatches; the picked one gets a white ring.
Row {
    id: sw
    property string value
    signal picked(string c)
    spacing: 8
    Repeater {
        model: ["#00BFEA", "#1A73D0", "#3FE0C5", "#79D9B0", "#2BD47A", "#B9ED73", "#FFC23D", "#FF8A5C", "#FF6FA8", "#8F6BFF"]
        Rectangle {
            required property string modelData
            readonly property bool on: sw.value.toUpperCase() === modelData
            width: 30; height: 30; radius: Theme.r(15)
            gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(modelData, 1.4) } GradientStop { position: 1; color: modelData } }
            border.width: on ? 3 : 1; border.color: on ? "white" : Qt.rgba(1, 1, 1, 0.5)
            scale: ma.containsMouse ? 1.15 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutBack } }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sound.play("bubble", 0.5); sw.picked(modelData) } }
        }
    }
}
