import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.core
import qs.services
import qs.components

// Notification bubbles: each one inflates in from the right like a soap
// bubble, wobbles while it settles, carries a countdown ring, and pops
// (scale up + fade) when dismissed.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    visible: Notifs.popups.length > 0 && (Quickshell.screens.length < 2 || modelData === Quickshell.screens[0])

    WlrLayershell.namespace: "aqua-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Ui.barBottom ? 12 + Ui.frameT : Ui.barReach - 2; right: 12 + Ui.frameT }
    implicitWidth: 400
    implicitHeight: Math.max(10, col.implicitHeight + 20)
    color: "transparent"

    // blur behind each bubble (one rounded region per live bubble)
    BackgroundEffect.blurRegion: Region { regions: parts.instances }
    Variants {
        id: parts
        model: Notifs.popups
        Region {
            required property var modelData
            readonly property var it: rep.count >= 0 ? rep.itemAt(Notifs.popups.findIndex(p => p.key === modelData.key)) : null
            x: it ? col.x + it.x : 0
            y: it ? col.y + it.y : 0
            width: it ? it.width : 0
            height: it ? it.height : 0
            radius: Theme.r(26)
        }
    }

    Column {
        id: col
        x: 10; y: 6
        width: parent.width - 20
        spacing: 10
        Repeater {
            id: rep
            model: Notifs.popups
            Item {
                id: bubble
                property bool isBubble: true
                property alias inner: glass
                required property var modelData
                width: col.width
                height: content.implicitHeight + 28
                property real life: 1
                property bool critical: modelData.urgency === NotificationUrgency.Critical

                GlassPanel {
                    id: glass
                    width: parent.width; height: parent.height
                    radius: Theme.r(26)
                    tintBottom: bubble.critical ? Theme.alpha(Theme.coral, 0.45) : Theme.alpha(Theme.ocean, 0.4)
                    x: parent.width
                    scale: 0.6
                    opacity: 0
                    Component.onCompleted: enter.start()
                    ParallelAnimation {
                        id: enter
                        NumberAnimation { target: glass; property: "x"; to: 0; duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                        NumberAnimation { target: glass; property: "scale"; to: 1; duration: Theme.slow; easing.type: Easing.OutElastic; easing.amplitude: 1.1; easing.period: 0.5 }
                        NumberAnimation { target: glass; property: "opacity"; to: 1; duration: Theme.normal }
                    }
                    ParallelAnimation {
                        id: popOut
                        NumberAnimation { target: glass; property: "scale"; to: 1.15; duration: Theme.fast }
                        NumberAnimation { target: glass; property: "opacity"; to: 0; duration: Theme.fast }
                        onFinished: Notifs.hidePopup(bubble.modelData)
                    }

                    RowLayout {
                        id: content
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 12
                        // app icon in a glossy orb
                        GlossOrb {
                            Layout.preferredWidth: 46; Layout.preferredHeight: 46
                            Layout.alignment: Qt.AlignTop
                            color: bubble.critical ? Theme.coral : Theme.accent
                            sound: ""
                            Image {
                                anchors.centerIn: parent
                                width: 28; height: 28
                                source: bubble.modelData.image || (bubble.modelData.icon ? Quickshell.iconPath(bubble.modelData.icon, "dialog-information") : Quickshell.iconPath("dialog-information"))
                                sourceSize: Qt.size(56, 56)
                                fillMode: Image.PreserveAspectFit
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            RowLayout {
                                Layout.fillWidth: true
                                Label { text: bubble.modelData.app || "Notification"; size: 11; color: Theme.textDim; Layout.fillWidth: true }
                                Label { text: Qt.formatTime(new Date(bubble.modelData.time), "h:mm"); size: 10; color: Theme.textDim }
                            }
                            Label {
                                text: bubble.modelData.summary
                                size: 14; font.weight: Font.Bold
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap; maximumLineCount: 2
                            }
                            Label {
                                text: bubble.modelData.body
                                visible: text.length > 0
                                size: 12; color: Theme.alpha(Theme.text, 0.88)
                                textFormat: Text.StyledText
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap; maximumLineCount: 4
                            }
                            Flow {
                                Layout.fillWidth: true
                                spacing: 6
                                visible: (bubble.modelData.actions || []).length > 0
                                Repeater {
                                    model: bubble.modelData.actions || []
                                    Rectangle {
                                        required property var modelData
                                        height: 26; width: al.implicitWidth + 22; radius: Theme.r(13)
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.5) * Theme.glassGloss) }
                                            GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.5) }
                                        }
                                        border.width: 1; border.color: "white"
                                        Label { id: al; anchors.centerIn: parent; text: modelData.text; size: 11; font.weight: Font.DemiBold }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: { Sound.play("toggle"); Notifs.invoke(bubble.modelData, modelData) } }
                                    }
                                }
                            }
                        }
                    }
                    // countdown: a thin liquid line along the bottom
                    Rectangle {
                        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 24; bottomMargin: 6 }
                        height: 3; radius: Theme.r(1.5)
                        width: (parent.width - 48) * bubble.life
                        color: Theme.alpha(Theme.ice, 0.8)
                        visible: !bubble.critical
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        z: -1
                        onClicked: m => { Sound.play("bubble"); popOut.start() }
                    }
                }
                NumberAnimation on life {
                    from: 1; to: 0
                    duration: 7000
                    running: !bubble.critical
                    paused: hover.containsMouse
                    onFinished: popOut.start()
                }
            }
        }
    }
}
