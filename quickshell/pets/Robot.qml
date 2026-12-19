import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// The notification robot: pops in under the notification bubbles to read
// out what just arrived. Its own small Overlay surface (input-transparent),
// so it's seen over windows like the notifications it announces.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]
    visible: primary && (robot.shown || hold.running)
    WlrLayershell.namespace: "aqua-robot"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins.top: 56 + Math.min(3, Notifs.popups.length) * 112
    margins.right: 14
    implicitWidth: 300; implicitHeight: 90
    color: "transparent"
    mask: Region {}
    Timer { id: hold; interval: 900 }

    component Emoji: Text { font.family: "Noto Color Emoji"; font.pixelSize: 34; renderType: Text.QtRendering }

// ── Robot: pops up to announce notifications ─────────────────────────
Item {
    id: robot
    visible: Config.data.pets.robot !== false
    width: 260; height: 70
    x: 20
    y: shown ? 10 : -120
    property bool shown: false
    onShownChanged: if (!shown) hold.restart()
    property string say: ""
    readonly property real notifStackHeight: Math.min(3, Notifs.popups.length) * 120 + 20
    Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    Connections {
        target: Notifs
        function onArrived(item) {
            if (Ui.dnd) return
            robot.say = (item.app ? item.app + ": " : "") + item.summary
            robot.shown = true
            hideRobot.restart()
        }
    }
    Timer { id: hideRobot; interval: 5000; onTriggered: robot.shown = false }
    Emoji { id: botFace; x: 200; y: 6; text: "🤖"; font.pixelSize: 42
        SequentialAnimation on rotation { running: robot.shown; loops: Animation.Infinite
            NumberAnimation { to: 8; duration: 300 } NumberAnimation { to: -8; duration: 300 } } }
    Rectangle {
        x: 0; y: 8; width: 190; height: 48; radius: 20
        color: Qt.rgba(1, 1, 1, 0.92)
        border.width: 2; border.color: Theme.accent
        Text {
            anchors.fill: parent; anchors.margins: 8
            text: "Beep boop! " + robot.say
            font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.textDark
            wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 2
            verticalAlignment: Text.AlignVCenter
        }
        Rectangle { x: 182; y: 18; width: 12; height: 12; rotation: 45; color: Qt.rgba(1, 1, 1, 0.92) }
    }
}
}
