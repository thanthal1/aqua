import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Niri
import qs.core
import qs.services
import qs.components

// The capture bar: screenshots and screen recording in one place.
// The screen sinks under deep-water glass, and a glass bar at the bottom has
//   Screenshot | Record   ·   Area | Screen | Window   ·   (sound)   ·   Cancel  [button]
// Drag anywhere to choose an area. For a screenshot the screen is frozen
// while you choose; a white flash and a little picture floating off to the
// corner say it's taken. A recording counts in 3-2-1 first.
// Enter takes it, Tab switches Screenshot / Record, Esc cancels.
PanelWindow {
    id: pk
    required property var modelData
    screen: modelData

    readonly property bool shown: Recorder.barShown
    readonly property bool picking: Recorder.ui === "picking"
    readonly property bool shot: Recorder.mode === "shot"
    readonly property string name: pk.screen ? pk.screen.name : ""
    readonly property string still: Recorder.isFrozen && Recorder.frozen[name] ? Recorder.frozen[name] : ""
    visible: shown
    WlrLayershell.namespace: "aqua-capture"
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
    readonly property bool areaReady: hasSel && selW >= 8 && selH >= 8
    // the screen the button was pressed on (the countdown and flash show there)
    property bool mine: false

    // the windows you can see on this screen: its active workspace's, focused first
    readonly property var windows: {
        const ws = Niri.workspaces.values.find(w => w.output === pk.name && w.active)
        if (!ws) return []
        return Niri.windows.values.filter(w => w.workspaceId === ws.id)
            .sort((a, b) => (b.focused ? 1 : 0) - (a.focused ? 1 : 0) || (b.id === ws.activeWindowId ? 1 : 0) - (a.id === ws.activeWindowId ? 1 : 0))
    }

    onPickingChanged: if (picking) { keys.forceActiveFocus() }
    Connections {
        target: Recorder
        // a fresh bar each time it opens: nothing selected
        function onGoRequested(screenName) { if (screenName === pk.name) pk.go() }
        function onUiChanged() { if (Recorder.ui === "freezing" && !pk.shown) { pk.hasSel = false; pk.mine = false; pk.dragging = false } }
    }

    readonly property bool ready: Recorder.aim === "area" ? areaReady
                                : Recorder.aim === "window" ? windows.length > 0 : true
    function go() {
        if (!picking || !ready) return
        mine = true
        const a = Recorder.aim
        if (shot) {
            if (a === "area") Recorder.shoot({ area: { screen: name, x: selX, y: selY, w: selW, h: selH } })
            else if (a === "screen") Recorder.shoot({ screen: name, w: pk.width, h: pk.height })
            else if (a === "window") Recorder.shoot({ window: windows[0].id })
        } else {
            if (a === "area") {
                const x = Math.round((pk.screen ? pk.screen.x : 0) + selX), y = Math.round((pk.screen ? pk.screen.y : 0) + selY)
                Recorder.begin({ region: x + "," + y + " " + Math.round(selW) + "x" + Math.round(selH) })
            } else Recorder.begin({ output: name })
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { Recorder.cancel(); e.accepted = true }
            else if (!pk.picking) return
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { pk.go(); e.accepted = true }
            else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { Recorder.setMode(pk.shot ? "record" : "shot"); e.accepted = true }
            else if (e.key === Qt.Key_A) { Recorder.aim = "area"; e.accepted = true }
            else if (e.key === Qt.Key_S) { Recorder.aim = "screen"; e.accepted = true }
            else if (e.key === Qt.Key_W && pk.shot) { Recorder.aim = "window"; e.accepted = true }
        }
    }

    // ---- the frozen screen (screenshots), under the water ----
    Image {
        anchors.fill: parent
        visible: pk.still !== ""
        source: pk.still ? "file://" + pk.still : ""
        cache: false
        smooth: false
        fillMode: Image.Stretch
    }

    // ---- the dimmed water, with a clear window where the selection is ----
    readonly property color dim: Qt.rgba(0.02, 0.14, 0.28, Recorder.ui === "flash" || Recorder.ui === "snapping" ? 0 : 0.55)
    readonly property bool cut: hasSel && Recorder.aim === "area"
    Rectangle { x: 0; y: 0; width: parent.width; height: pk.cut ? pk.selY : parent.height; color: pk.dim }
    Rectangle { visible: pk.cut; x: 0; y: pk.selY + pk.selH; width: parent.width; height: parent.height - y; color: pk.dim }
    Rectangle { visible: pk.cut; x: 0; y: pk.selY; width: pk.selX; height: pk.selH; color: pk.dim }
    Rectangle { visible: pk.cut; x: pk.selX + pk.selW; y: pk.selY; width: parent.width - x; height: pk.selH; color: pk.dim }

    // Screen aim: the whole screen glows at its edge
    Rectangle {
        anchors.fill: parent
        visible: Recorder.aim === "screen" && pk.picking
        color: "transparent"
        border.width: 4; border.color: Theme.alpha(pk.shot ? Theme.aqua : Theme.coral, 0.8)
        Rectangle { anchors.fill: parent; anchors.margins: 4; color: "transparent"; border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.55) }
    }

    // the selection's frame: a glow with a white rim, and its size
    Rectangle {
        visible: pk.cut && Recorder.ui !== "flash"
        x: pk.selX - 2; y: pk.selY - 2; width: pk.selW + 4; height: pk.selH + 4
        color: "transparent"; radius: Theme.r(4)
        border.width: 2; border.color: "white"
        Rectangle {
            anchors.fill: parent; anchors.margins: -4; radius: Theme.r(8); color: "transparent"
            border.width: 4; border.color: Theme.alpha(pk.shot ? Theme.aqua : Theme.coral, 0.55)
        }
        Repeater {
            model: 4
            Rectangle {
                required property int index
                width: 12; height: 12; radius: Theme.r(6)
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
            y: parent.height + 10 > pk.height - 190 ? -height - 10 : parent.height + 10
            width: sizeLabel.implicitWidth + 20; height: 26; radius: Theme.r(13)
            color: Theme.alpha(Theme.ocean, 0.85); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
            Label {
                id: sizeLabel
                anchors.centerIn: parent
                // in real pixels, which is what the picture or video will be
                readonly property real s: pk.screen && pk.screen.devicePixelRatio ? pk.screen.devicePixelRatio : 1
                text: Math.round(pk.selW * s) + " × " + Math.round(pk.selH * s)
                size: 12; color: "white"
            }
        }
    }

    // drag to choose an area (from any aim); in Screen aim a click takes the screen
    MouseArea {
        anchors.fill: parent
        enabled: pk.picking
        cursorShape: Qt.CrossCursor
        property bool moved: false
        onPressed: m => { pk.sx = pk.ex = m.x; pk.sy = pk.ey = m.y; pk.dragging = true; moved = false }
        onPositionChanged: m => {
            if (!pk.dragging) return
            pk.ex = Math.max(0, Math.min(pk.width, m.x)); pk.ey = Math.max(0, Math.min(pk.height, m.y))
            if (!moved && (pk.selW > 4 || pk.selH > 4)) { moved = true; Recorder.aim = "area" }
            if (moved) pk.hasSel = true
        }
        onReleased: {
            pk.dragging = false
            if (moved) pk.hasSel = pk.selW >= 8 && pk.selH >= 8
            else if (Recorder.aim === "screen") pk.go()
            else if (Recorder.aim === "area") pk.hasSel = false
        }
    }

    // ---- hint, top centre ----
    GlassPanel {
        visible: pk.picking && !pk.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        y: 80
        width: hint.implicitWidth + 40; height: 40; radius: Theme.r(20)
        Label {
            id: hint
            anchors.centerIn: parent
            readonly property string verb: pk.shot ? "capture" : "record"
            text: (Recorder.aim === "area" ? (pk.hasSel ? "Drag again to change the area" : "Drag to " + hint.verb + " an area")
                 : Recorder.aim === "screen" ? "Click to " + hint.verb + " this screen  ·  or drag an area"
                 : "Pick a window below  ·  or drag an area")
                 + (pk.still ? "  ·  the screen is paused" : "") + "  ·  Tab switches  ·  Esc cancels"
            size: 13
        }
    }

    // ---- Window aim: the windows on this screen ----
    GlassPanel {
        id: winBar
        visible: pk.picking && !pk.dragging && Recorder.aim === "window"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: bar.top; anchors.bottomMargin: 14
        width: Math.min(pk.width - 80, winRow.implicitWidth + 28); height: 60; radius: Theme.r(22)
        clip: true
        Row {
            id: winRow
            anchors.centerIn: parent
            spacing: 8
            Label { visible: pk.windows.length === 0; text: "No windows on this screen"; size: 13; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: pk.windows
                Rectangle {
                    id: chip
                    required property var modelData
                    required property int index
                    width: Math.min(260, chipRow.implicitWidth + 24); height: 42; radius: Theme.r(14)
                    color: chipMa.containsMouse ? Theme.alpha(Theme.aqua, 0.45) : index === 0 ? Theme.alpha(Theme.aqua, 0.22) : Qt.rgba(1, 1, 1, 0.12)
                    border.width: 1; border.color: chipMa.containsMouse || index === 0 ? Theme.aqua : Qt.rgba(1, 1, 1, 0.4)
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Row {
                        id: chipRow
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        spacing: 8
                        Image {
                            width: 24; height: 24; sourceSize: Qt.size(48, 48)
                            anchors.verticalCenter: parent.verticalCenter
                            source: Quickshell.iconPath(AppIcons.icon(chip.modelData.appId), "application-x-executable")
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 200)
                            elide: Text.ElideRight
                            text: chip.modelData.title || chip.modelData.appId
                            size: 12
                        }
                    }
                    MouseArea {
                        id: chipMa
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { pk.mine = true; Recorder.shoot({ window: chip.modelData.id }) }
                    }
                }
            }
        }
    }

    // ---- the capture bar, bottom centre ----
    GlassPanel {
        id: bar
        visible: pk.picking && !pk.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 110
        width: row.implicitWidth + 28; height: 66; radius: Theme.r(33)
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 12

            // Screenshot | Record: a glossy two-way switch with a sliding bead
            Rectangle {
                id: seg
                anchors.verticalCenter: parent.verticalCenter
                width: segRow.implicitWidth + 8; height: 46; radius: Theme.r(23)
                color: Qt.rgba(0, 0.12, 0.24, 0.35); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                Rectangle {
                    y: 4; height: parent.height - 8; radius: Theme.r(height / 2)
                    x: pk.shot ? 4 : shotSeg.width + 4
                    width: pk.shot ? shotSeg.width : recSeg.width
                    Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: pk.shot ? "#A8F0FF" : "#FFB0A4" }
                        GradientStop { position: 0.5; color: pk.shot ? "#2FB6E8" : "#F0604E" }
                        GradientStop { position: 1; color: pk.shot ? "#0E5E9C" : "#A82A22" }
                    }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.85)
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                        height: parent.height * 0.45; radius: Theme.r(height / 2)
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.7) * Theme.glassGloss) }
                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.05) * Theme.glassGloss) }
                        }
                    }
                }
                Row {
                    id: segRow
                    x: 4; anchors.verticalCenter: parent.verticalCenter
                    SegItem { id: shotSeg; value: "shot"; label: "Screenshot"; glyph: Recorder.gCamera; can: true }
                    SegItem { id: recSeg; value: "record"; label: Recorder.state === "idle" ? "Record" : "Recording…"; glyph: Recorder.gVideo; can: Recorder.state === "idle" }
                }
            }

            Rectangle { width: 1; height: 34; color: Qt.rgba(1, 1, 1, 0.35); anchors.verticalCenter: parent.verticalCenter }

            // what to aim at
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: [{ v: "area", t: "Area" }, { v: "screen", t: "Screen" }, { v: "window", t: "Window" }]
                    Pill {
                        required property var modelData
                        visible: modelData.v !== "window" || pk.shot
                        text: modelData.t
                        on: Recorder.aim === modelData.v
                        onClicked: Recorder.aim = modelData.v
                    }
                }
            }

            // sound, for a recording
            Rectangle { visible: !pk.shot; width: 1; height: 34; color: Qt.rgba(1, 1, 1, 0.35); anchors.verticalCenter: parent.verticalCenter }
            Row {
                visible: !pk.shot
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Label { text: "Sound"; size: 13; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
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

            // the big button: aqua for a screenshot, red for a recording
            Item {
                width: goLabel.implicitWidth + 66; height: 46
                anchors.verticalCenter: parent.verticalCenter
                opacity: pk.ready ? 1 : 0.5
                Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                Rectangle {
                    anchors.fill: parent; radius: Theme.r(23)
                    scale: goMa.pressed && pk.ready ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: pk.shot ? (goMa.containsMouse ? "#C8F6FF" : "#9EEBFF") : (goMa.containsMouse ? "#FF9C8C" : "#FF7A66") }
                        GradientStop { position: 0.5; color: pk.shot ? "#2FB6E8" : "#E8483A" }
                        GradientStop { position: 1; color: pk.shot ? "#0E5E9C" : "#A82A22" }
                    }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.85)
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                        height: parent.height * 0.46; radius: Theme.r(21)
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.6) * Theme.glassGloss) }
                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.04) * Theme.glassGloss) }
                        }
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Label { visible: pk.shot; text: Recorder.gCamera; size: 17; color: Theme.onAccent; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle { visible: !pk.shot; width: 14; height: 14; radius: Theme.r(7); color: "white"; anchors.verticalCenter: parent.verticalCenter }
                        Label {
                            id: goLabel
                            readonly property string what: Recorder.aim === "area" ? (pk.areaReady ? "area" : "an area") : Recorder.aim === "screen" ? "screen" : "window"
                            text: (pk.shot ? "Capture " : "Record ") + goLabel.what
                            size: 14; font.weight: Font.DemiBold; color: Theme.onAccent
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
                MouseArea { id: goMa; anchors.fill: parent; hoverEnabled: true; cursorShape: pk.ready ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: pk.go() }
            }
        }
    }

    component SegItem: Item {
        id: segItem
        property string value: ""
        property string label: ""
        property string glyph: ""
        property bool can: true
        readonly property bool sel: Recorder.mode === value
        width: segLbl.implicitWidth + 44; height: 38
        opacity: can ? 1 : 0.45
        Row {
            anchors.centerIn: parent
            spacing: 7
            Label { text: segItem.glyph; size: 16; color: segItem.sel ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
            Label { id: segLbl; text: segItem.label; size: 13; font.weight: Font.DemiBold; color: segItem.sel ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; enabled: segItem.can; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.setMode(segItem.value) }
    }

    // ---- the shot: a white flash, then the picture floats off to the corner ----
    Item {
        id: flashLayer
        anchors.fill: parent
        visible: (Recorder.ui === "snapping" || Recorder.ui === "flash") && pk.mine
        readonly property var from: Recorder.shotFrom && Recorder.shotFrom.screen === pk.name && Recorder.shotFrom.w > 0
                                    ? Recorder.shotFrom : { x: pk.width * 0.2, y: pk.height * 0.2, w: pk.width * 0.6, h: pk.height * 0.6 }
        // from a still the picture is already known, so it flashes the moment
        // you press; otherwise (a window, or live) once it's saved
        property bool fromStill: false
        property bool ran: false
        Connections {
            target: Recorder
            function onUiChanged() {
                if (Recorder.ui === "none") { flashLayer.ran = false; return }
                if (!pk.mine || flashLayer.ran) return
                if (Recorder.ui === "snapping" && pk.still && Recorder.shotFrom) { flashLayer.fromStill = true; flashLayer.ran = true; flashAnim.restart() }
                else if (Recorder.ui === "flash") { flashLayer.fromStill = false; flashLayer.ran = true; flashAnim.restart() }
            }
        }
        Rectangle { id: whiteout; anchors.fill: parent; color: "white"; opacity: 0 }
        Rectangle {
            id: card
            radius: Theme.r(10); color: "white"
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.9)
            opacity: 0
            Image {
                anchors.fill: parent; anchors.margins: 4
                readonly property real s: pk.screen && pk.screen.devicePixelRatio ? pk.screen.devicePixelRatio : 1
                source: flashLayer.fromStill ? (pk.still ? "file://" + pk.still : "")
                      : Recorder.ui === "flash" && Recorder.lastShot ? "file://" + Recorder.lastShot : ""
                sourceClipRect: flashLayer.fromStill ? Qt.rect(flashLayer.from.x * s, flashLayer.from.y * s, flashLayer.from.w * s, flashLayer.from.h * s) : undefined
                fillMode: Image.PreserveAspectFit
                cache: false
            }
        }
        SequentialAnimation {
            id: flashAnim
            ScriptAction { script: { card.x = flashLayer.from.x; card.y = flashLayer.from.y; card.width = flashLayer.from.w; card.height = flashLayer.from.h } }
            ParallelAnimation {
                NumberAnimation { target: whiteout; property: "opacity"; from: 0.85; to: 0; duration: 380; easing.type: Easing.OutQuad }
                SequentialAnimation {
                    PropertyAction { target: card; property: "opacity"; value: 1 }
                    PauseAnimation { duration: 120 }
                    ParallelAnimation {
                        NumberAnimation { target: card; property: "x"; to: pk.width - 300; duration: 520; easing.type: Easing.InOutCubic }
                        NumberAnimation { target: card; property: "y"; to: pk.height - 120 - 240 * flashLayer.from.h / Math.max(1, flashLayer.from.w); duration: 520; easing.type: Easing.InOutCubic }
                        NumberAnimation { target: card; property: "width"; to: 240; duration: 520; easing.type: Easing.InOutCubic }
                        NumberAnimation { target: card; property: "height"; to: 240 * flashLayer.from.h / Math.max(1, flashLayer.from.w); duration: 520; easing.type: Easing.InOutCubic }
                    }
                    NumberAnimation { target: card; property: "opacity"; to: 0; duration: 220 }
                }
            }
        }
    }

    // ---- 3, 2, 1: a glossy bubble in the middle of what's being recorded ----
    Item {
        // on the screen being recorded: the one the button was pressed on, or
        // the one a keybind or IPC asked for
        visible: Recorder.ui === "countdown" && (pk.mine
                 || (!!Recorder.target && !!pk.screen && Recorder.target.output === pk.screen.name))
        x: pk.cut ? pk.selX + pk.selW / 2 - width / 2 : pk.width / 2 - width / 2
        y: pk.cut ? pk.selY + pk.selH / 2 - height / 2 : pk.height / 2 - height / 2
        width: 150; height: 150
        Rectangle {
            id: bubble
            anchors.fill: parent; radius: Theme.r(width / 2)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.75) * Theme.glassGloss) }
                GradientStop { position: 0.45; color: Theme.alpha(Theme.aqua, 0.7) }
                GradientStop { position: 1; color: Theme.alpha(Theme.ocean, 0.85) }
            }
            border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.9)
            Rectangle {
                x: parent.width * 0.2; y: parent.height * 0.08
                width: parent.width * 0.6; height: parent.height * 0.36; radius: Theme.r(height / 2)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.85) * Theme.glassGloss) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) }
                }
            }
            Label {
                anchors.centerIn: parent
                text: Recorder.count
                size: 72; font.weight: Font.Bold; color: Theme.onAccent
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
