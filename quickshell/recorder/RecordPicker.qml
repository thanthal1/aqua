import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The screen-recording picker: the screen dims under deep-water glass, you
// drag out an area (or keep the whole screen), pick the sound, and press
// Record. A 3-2-1 bubble counts in, and the overlay is gone before the first
// frame. Enter records, Esc cancels.
PanelWindow {
    id: pk
    required property var modelData
    screen: modelData

    readonly property bool shown: Recorder.state === "picking" || Recorder.state === "countdown"
    visible: shown
    WlrLayershell.namespace: "aqua-record-picker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // the selection, in this screen's logical pixels
    property real sx: 0; property real sy: 0; property real ex: 0; property real ey: 0
    property bool dragging: false
    property bool hasSel: false
    readonly property real selX: Math.min(sx, ex)
    readonly property real selY: Math.min(sy, ey)
    readonly property real selW: Math.abs(ex - sx)
    readonly property real selH: Math.abs(ey - sy)
    // which screen the countdown shows on: the one Record was pressed on
    property bool mine: false

    onShownChanged: if (shown && Recorder.state === "picking") { hasSel = false; dragging = false; mine = false; keys.forceActiveFocus() }

    function record() {
        mine = true
        if (hasSel && selW >= 16 && selH >= 16) {
            const x = Math.round((pk.screen ? pk.screen.x : 0) + selX), y = Math.round((pk.screen ? pk.screen.y : 0) + selY)
            Recorder.begin({ region: x + "," + y + " " + Math.round(selW) + "x" + Math.round(selH) })
        } else {
            Recorder.begin({ output: pk.screen ? pk.screen.name : "" })
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { Recorder.cancel(); e.accepted = true }
            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && Recorder.state === "picking") { pk.record(); e.accepted = true }
        }
    }

    // ---- the dimmed water, with a clear window where the selection is ----
    readonly property color dim: Qt.rgba(0.02, 0.14, 0.28, 0.55)
    Rectangle { x: 0; y: 0; width: parent.width; height: pk.hasSel ? pk.selY : parent.height; color: pk.dim }
    Rectangle { visible: pk.hasSel; x: 0; y: pk.selY + pk.selH; width: parent.width; height: parent.height - y; color: pk.dim }
    Rectangle { visible: pk.hasSel; x: 0; y: pk.selY; width: pk.selX; height: pk.selH; color: pk.dim }
    Rectangle { visible: pk.hasSel; x: pk.selX + pk.selW; y: pk.selY; width: parent.width - x; height: pk.selH; color: pk.dim }

    // the selection's frame: an aqua glow with a white rim, and its size
    Rectangle {
        visible: pk.hasSel
        x: pk.selX - 2; y: pk.selY - 2; width: pk.selW + 4; height: pk.selH + 4
        color: "transparent"; radius: 4
        border.width: 2; border.color: "white"
        Rectangle {
            anchors.fill: parent; anchors.margins: -4; radius: 8; color: "transparent"
            border.width: 4; border.color: Theme.alpha(Theme.aqua, 0.55)
        }
        Repeater {
            model: 4
            Rectangle {
                required property int index
                width: 12; height: 12; radius: 6
                x: (index % 2 ? parent.width : 0) - 6; y: (index > 1 ? parent.height : 0) - 6
                gradient: Gradient {
                    GradientStop { position: 0; color: "white" }
                    GradientStop { position: 1; color: Theme.aqua }
                }
                border.width: 1; border.color: Theme.ocean
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height + 10 > pk.height - 120 ? -height - 10 : parent.height + 10
            width: sizeLabel.implicitWidth + 20; height: 26; radius: 13
            color: Theme.alpha(Theme.ocean, 0.85); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
            Label {
                id: sizeLabel
                anchors.centerIn: parent
                // in real pixels, which is what the video will be
                readonly property real s: pk.screen && pk.screen.devicePixelRatio ? pk.screen.devicePixelRatio : 1
                text: Math.round(pk.selW * s) + " × " + Math.round(pk.selH * s)
                size: 12; color: "white"
            }
        }
    }

    // drag to choose an area; a click without a drag goes back to the whole screen
    MouseArea {
        anchors.fill: parent
        enabled: Recorder.state === "picking"
        cursorShape: Qt.CrossCursor
        onPressed: m => { pk.sx = pk.ex = m.x; pk.sy = pk.ey = m.y; pk.dragging = true; pk.hasSel = false }
        onPositionChanged: m => {
            if (!pk.dragging) return
            pk.ex = Math.max(0, Math.min(pk.width, m.x)); pk.ey = Math.max(0, Math.min(pk.height, m.y))
            pk.hasSel = pk.selW > 4 || pk.selH > 4
        }
        onReleased: { pk.dragging = false; pk.hasSel = pk.selW >= 16 && pk.selH >= 16 }
    }

    // ---- hint, top centre ----
    GlassPanel {
        visible: Recorder.state === "picking" && !pk.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        y: 80
        width: hint.implicitWidth + 40; height: 40; radius: 20
        Label {
            id: hint
            anchors.centerIn: parent
            text: pk.hasSel ? "Drag again to change the area  ·  click to go back to the whole screen  ·  Esc to cancel"
                            : "Drag to record an area  ·  or record the whole screen  ·  Esc to cancel"
            size: 13
        }
    }

    // ---- toolbar, bottom centre ----
    GlassPanel {
        id: bar
        visible: Recorder.state === "picking" && !pk.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 110
        width: row.implicitWidth + 36; height: 64; radius: 32
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 14
            Label { text: "Sound"; size: 13; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: [{ v: "off", t: "None" }, { v: "system", t: "What's playing" }, { v: "mic", t: "Microphone" }]
                    Pill {
                        required property var modelData
                        text: modelData.t
                        on: (Config.data.recordAudio || "system") === modelData.v
                        onClicked: Config.set("recordAudio", modelData.v)
                    }
                }
            }
            Rectangle { width: 1; height: 34; color: Qt.rgba(1, 1, 1, 0.35); anchors.verticalCenter: parent.verticalCenter }
            Pill { text: "Cancel"; anchors.verticalCenter: parent.verticalCenter; onClicked: Recorder.cancel() }
            // the big red record button
            Item {
                width: recLabel.implicitWidth + 64; height: 44
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    anchors.fill: parent; radius: 22
                    scale: recMa.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: recMa.containsMouse ? "#FF9C8C" : "#FF7A66" }
                        GradientStop { position: 0.5; color: "#E8483A" }
                        GradientStop { position: 1; color: "#A82A22" }
                    }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.8)
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                        height: parent.height * 0.46; radius: 20
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.6) }
                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.04) }
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Rectangle { width: 14; height: 14; radius: 7; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                        Label {
                            id: recLabel
                            text: pk.hasSel ? "Record area" : "Record screen"
                            size: 14; font.weight: Font.DemiBold; color: "white"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                MouseArea { id: recMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pk.record() }
            }
        }
    }

    // ---- 3, 2, 1: a glossy bubble in the middle of what's being recorded ----
    Item {
        // on the screen being recorded: the one Record was pressed on, or the
        // one a keybind or IPC asked for
        visible: Recorder.state === "countdown" && (pk.mine
                 || (!!Recorder.target && !!pk.screen && Recorder.target.output === pk.screen.name))
        x: pk.hasSel ? pk.selX + pk.selW / 2 - width / 2 : pk.width / 2 - width / 2
        y: pk.hasSel ? pk.selY + pk.selH / 2 - height / 2 : pk.height / 2 - height / 2
        width: 150; height: 150
        Rectangle {
            id: bubble
            anchors.fill: parent; radius: width / 2
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.75) }
                GradientStop { position: 0.45; color: Theme.alpha(Theme.aqua, 0.7) }
                GradientStop { position: 1; color: Theme.alpha(Theme.ocean, 0.85) }
            }
            border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.9)
            Rectangle {
                x: parent.width * 0.2; y: parent.height * 0.08
                width: parent.width * 0.6; height: parent.height * 0.36; radius: height / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.85) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                }
            }
            Label {
                anchors.centerIn: parent
                text: Recorder.count
                size: 72; font.weight: Font.Bold; color: "white"
            }
        }
        // each number pops in
        Connections {
            target: Recorder
            function onCountChanged() { pop.restart() }
        }
        SequentialAnimation {
            id: pop
            NumberAnimation { target: bubble; property: "scale"; from: 0.6; to: 1.08; duration: 220; easing.type: Easing.OutBack }
            NumberAnimation { target: bubble; property: "scale"; to: 1; duration: 160 }
        }
    }
}
