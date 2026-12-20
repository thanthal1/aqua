import QtQuick
import qs.core

// A recessed glass text field: frosted well, inner shadow, a glow ring
// when focused. `edited(text)` fires as you type.
Rectangle {
    id: f
    property alias text: input.text
    property alias echoMode: input.echoMode
    property string placeholder: ""
    property bool mono: false
    property string prefix: ""            // a small fixed label inside the field, e.g. "$"
    readonly property bool focused: input.activeFocus
    signal edited(string text)
    signal accepted()
    function focusInput() { input.forceActiveFocus() }

    implicitHeight: 32
    implicitWidth: 200
    radius: Theme.r(11)
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(0.02, 0.18, 0.40, 0.34) }
        GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, (0.10) * Theme.glassGloss) }
        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.22) * Theme.glassGloss) }
    }
    border.width: f.focused ? 1.6 : 1
    border.color: f.focused ? Theme.aqua : Qt.rgba(1, 1, 1, 0.4)
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }

    // focus glow
    Rectangle {
        anchors.fill: parent; anchors.margins: -3
        radius: parent.radius + 3
        color: "transparent"
        border.width: 3; border.color: Theme.alpha(Theme.aqua, 0.35)
        opacity: f.focused ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }

    Text {
        id: pre
        visible: f.prefix !== ""
        x: 10; anchors.verticalCenter: parent.verticalCenter
        text: f.prefix
        color: Theme.aqua; font.family: "monospace"; font.pixelSize: 12; font.bold: true
    }
    TextInput {
        id: input
        anchors { left: pre.visible ? pre.right : parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: pre.visible ? 6 : 10; anchors.rightMargin: 10
        clip: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: "white"
        font.family: f.mono ? "monospace" : Theme.fontUi
        font.pixelSize: f.mono ? 12 : 13
        selectByMouse: true
        onTextEdited: f.edited(text)
        onAccepted: f.accepted()
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: !input.text && !input.activeFocus
            text: f.placeholder
            color: Theme.textDim; opacity: 0.7
            font: input.font
            elide: Text.ElideRight
        }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; acceptedButtons: Qt.NoButton }
}
