import QtQuick
import Quickshell
import Quickshell.Niri
import qs.core
import qs.components

// Workspaces as glass spheres: the active one swells and glows aqua,
// occupied ones hold a little mint liquid, empty ones are clear glass.
// Scroll anywhere on the row to swim between workspaces.
Item {
    id: ws
    property string screenName: ""
    readonly property var list: Niri.workspaces.values
        .filter(w => !screenName || w.output === screenName)
        .sort((a, b) => a.idx - b.idx)
    implicitWidth: row.implicitWidth
    implicitHeight: 32

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7
        Repeater {
            model: ws.list
            Item {
                id: cell
                required property var modelData
                readonly property bool on: modelData.focused || modelData.active && !modelData.focused && false
                width: modelData.focused ? 34 : 22
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                Behavior on width { SpringAnimation { spring: 3.5; damping: 0.25 } }

                // glow
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 12; height: parent.height + 12; radius: Theme.r(height / 2)
                    color: Theme.alpha(Theme.accent, 0.35)
                    visible: cell.modelData.focused
                    opacity: 0.5
                    SequentialAnimation on opacity {
                        running: cell.modelData.focused && Theme.ambient; loops: Animation.Infinite
                        NumberAnimation { to: 0.9; duration: 1600; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.4; duration: 1600; easing.type: Easing.InOutSine }
                    }
                }
                Rectangle {
                    id: sphere
                    anchors.fill: parent
                    radius: Theme.r(height / 2)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, cell.modelData.focused ? 0.95 : 0.6)
                    gradient: Gradient {
                        GradientStop { position: 0; color: cell.modelData.focused ? Qt.lighter(Theme.accent, 1.4) : Qt.rgba(1, 1, 1, 0.35) }
                        GradientStop { position: 0.5; color: cell.modelData.focused ? Theme.accent : Qt.rgba(1, 1, 1, 0.08) }
                        GradientStop { position: 1; color: cell.modelData.focused ? Theme.ocean
                                       : cell.modelData.urgent ? Theme.coral
                                       : cell.modelData.activeWindowId > 0 ? Theme.alpha(Theme.mint, 0.85) : Qt.rgba(0.6, 0.9, 1, 0.15) }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 2; width: parent.width - 8; height: parent.height * 0.45; radius: Theme.r(height / 2)
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.9) * Theme.glassGloss) }
                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.05) * Theme.glassGloss) }
                        }
                    }
                    Label {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: 1
                        text: cell.modelData.name || cell.modelData.idx
                        size: 10; font.weight: Font.Bold
                        visible: cell.modelData.focused
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Niri.dispatch(["focus-workspace", cell.modelData.idx.toString()])
                }
            }
        }
    }
    WheelHandler {
        onWheel: e => Niri.dispatch([e.angleDelta.y > 0 ? "focus-workspace-up" : "focus-workspace-down"])
    }
}
