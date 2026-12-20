import QtQuick
import qs.core
import qs.components

// Sub-tabs inside a settings page (noctalia's NTabBar, in glass).
Row {
    id: st
    property var tabs: []          // labels
    property int current: 0
    spacing: 6
    Repeater {
        model: st.tabs
        Rectangle {
            required property string modelData
            required property int index
            readonly property bool on: st.current === index
            width: tl.implicitWidth + 32; height: 32; radius: Theme.r(16)
            gradient: Gradient {
                GradientStop { position: 0; color: on ? Qt.lighter(Theme.aqua, 1.25) : Qt.rgba(1, 1, 1, ma.containsMouse ? 0.2 : 0.1) }
                GradientStop { position: 1; color: on ? Theme.ocean : Qt.rgba(1, 1, 1, 0.05) }
            }
            border.width: 1; border.color: Qt.rgba(1, 1, 1, on ? 0.9 : 0.3)
            Label { id: tl; anchors.centerIn: parent; text: modelData; size: 12; font.weight: Font.DemiBold }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { Sound.play("toggle", 0.4); st.current = index } }
        }
    }
}
