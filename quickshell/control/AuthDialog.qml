import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The administrator password sheet: polkit's requests (Polkit service).
// Enter submits, Esc cancels; a wrong password shakes it and says so.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]
    readonly property var flow: Polkit.flow
    visible: Polkit.active || sheet.opacity > 0.01

    WlrLayershell.namespace: "aqua-auth"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Polkit.active && primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    BackgroundEffect.blurRegion: Region {
        x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height; radius: Theme.r(34)
    }

    Connections {
        target: w.flow
        function onAuthenticationFailed() { shake.restart(); Sound.play("error"); field.text = "" }
        function onIsResponseRequiredChanged() { if (w.flow && w.flow.isResponseRequired) field.forceFocus() }
    }
    onFlowChanged: { field.text = ""; if (flow) { Sound.play("notify"); field.forceFocus() } }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0.04, 0.1, Polkit.active ? 0.5 : 0)
        Behavior on color { ColorAnimation { duration: Theme.normal } }
        MouseArea { anchors.fill: parent }
    }

    GlassPanel {
        id: sheet
        width: 460
        height: col.implicitHeight + 56
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: shakeX
        property real shakeX: 0
        radius: Theme.r(34)
        opacity: Polkit.active ? 1 : 0
        scale: Polkit.active ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: sheet; property: "shakeX"; to: -14; duration: 50 }
            NumberAnimation { target: sheet; property: "shakeX"; to: 12; duration: 70 }
            NumberAnimation { target: sheet; property: "shakeX"; to: -8; duration: 70 }
            NumberAnimation { target: sheet; property: "shakeX"; to: 0; duration: 60 }
        }

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 28 }
            spacing: 14

            RowLayout {
                spacing: 14
                GlossOrb {
                    Layout.preferredWidth: 58; Layout.preferredHeight: 58
                    color: Theme.sunGold; color2: Theme.mix(Theme.sunGold, Theme.abyss, 0.45)
                    glyph: "󰒃"; glyphSize: 26
                }
                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true
                    Label { text: "Administrator access"; display: true; size: 20; font.weight: Font.Bold }
                    Label {
                        Layout.fillWidth: true
                        text: w.flow && w.flow.selectedIdentity ? "As " + Polkit.who(w.flow.selectedIdentity) : "Your password is needed"
                        size: 12; color: Theme.textDim; elide: Text.ElideRight
                    }
                }
            }
            Label {
                Layout.fillWidth: true
                text: w.flow ? w.flow.message : ""
                size: 13; wrapMode: Text.WordWrap
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: w.flow ? (w.flow.actionId || "") : ""
                size: 10; color: Theme.textDim; elide: Text.ElideMiddle
            }
            AquaField {
                id: field
                Layout.fillWidth: true
                prefix: "󰌾"
                placeholder: w.flow && w.flow.inputPrompt ? w.flow.inputPrompt.replace(/:\s*$/, "") : "Password"
                echoMode: w.flow && w.flow.responseVisible ? TextInput.Normal : TextInput.Password
                enabled: w.flow !== null && w.flow.isResponseRequired
                function forceFocus() { focusTimer.restart() }
                onAccepted: Polkit.submit(field.text)
                Keys.onEscapePressed: Polkit.cancel()
                Timer { id: focusTimer; interval: 60; onTriggered: field.focusInput() }
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: w.flow ? w.flow.supplementaryMessage : ""
                size: 12; wrapMode: Text.WordWrap
                color: w.flow && w.flow.supplementaryIsError ? Theme.coral : Theme.textDim
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 10
                Item { Layout.fillWidth: true }
                StudioButton { glyph: "󰅖"; text: "Cancel"; onClicked: Polkit.cancel() }
                StudioButton {
                    glyph: "󰄬"; text: "Authenticate"; primary: true
                    enabled: w.flow !== null && w.flow.isResponseRequired
                    onClicked: Polkit.submit(field.text)
                }
            }
        }
    }
}
