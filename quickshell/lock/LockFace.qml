import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// Everything drawn on the lock screen. Used by the real session-lock
// surface, and by the harmless `preview` overlay (ipc call lock preview)
// so the look can be checked without actually locking the session.
Item {
    id: surface
    required property var owner     // the Lock scope: password, busy, failed, message, tryUnlock()
                                    // (the login screen, greeter.qml, is an owner too: it adds
                                    //  greeter: true and background: a picture file)
    readonly property bool greeter: owner.greeter === true
    // the face sits on a darkened wallpaper whatever the style, so its text
    // stays light even when a light style (Zen, DORFic) makes Theme.text dark
    readonly property color ink: "white"
    readonly property color inkDim: Qt.rgba(1, 1, 1, 0.72)
    // background: the current wallpaper, softly blurred and darkened
    WallpaperImage {
        id: bg
        anchors.fill: parent
        source: surface.owner.background ? "file://" + surface.owner.background : Wallpapers.still(Daylight.shownPhase)
        layout: surface.owner.background ? (surface.owner.backgroundLayout || {}) : Wallpapers.layout
        decodeMax: 1600      // it's blurred
        // as a layer: a hidden WallpaperImage (it's several items deep) gave
        // a separate MultiEffect nothing to draw
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.85
            blurMax: 48
            brightness: -0.12
            saturation: 0.15
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0.1, 0.25, 0.15) }
            GradientStop { position: 1; color: Qt.rgba(0, 0.05, 0.15, 0.6) }
        }
    }
    // drifting bubbles
    Repeater {
        model: Theme.animate ? 26 : 0
        Image {
            required property int index
            readonly property real sz: 10 + (index * 41 % 70)
            source: "../assets/bubble.svg"
            width: sz; height: sz
            sourceSize: Qt.size(sz * 2, sz * 2)
            x: (index * 211) % surface.width
            opacity: 0.55
            NumberAnimation on y { from: surface.height + 80; to: -100; duration: 9000 + (index * 1301) % 11000; loops: Animation.Infinite }
        }
    }

    // clock
    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.12
        spacing: -10
        Text {
            id: bigClock
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(clock.date, Config.data.use24h ? "HH:mm" : "h:mm")
            font.family: Theme.fontDisplay
            font.pixelSize: Math.min(220, surface.height * 0.2)
            font.weight: Font.Light
            color: Qt.rgba(1, 1, 1, 0.82)
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true; shadowColor: Theme.accent; shadowBlur: 1.0; shadowVerticalOffset: 0
                shadowScale: 1.02
            }
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM")
            display: true; size: 30
            color: surface.ink
        }
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 16
            visible: Weather.ready
            spacing: 10
            Glyph { text: Weather.glyph; size: 20; color: Theme.ice; anchors.verticalCenter: parent.verticalCenter }
            Label { text: Weather.temp + "  ·  " + Weather.description; size: 18; color: surface.inkDim; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // password capsule
    Item {
        id: auth
        width: 440; height: 210
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.58
        property real shake: 0
        transform: Translate { x: auth.shake }
        SequentialAnimation {
            id: shakeAnim
            loops: 1
            NumberAnimation { target: auth; property: "shake"; to: -18; duration: 50 }
            NumberAnimation { target: auth; property: "shake"; to: 16; duration: 70 }
            NumberAnimation { target: auth; property: "shake"; to: -10; duration: 70 }
            NumberAnimation { target: auth; property: "shake"; to: 6; duration: 70 }
            NumberAnimation { target: auth; property: "shake"; to: 0; duration: 60 }
        }
        Connections { target: surface.owner; function onFailedChanged() { if (surface.owner.failed) shakeAnim.restart() } }

        // avatar orb with the authentication ring
        Item {
            id: avatar
            width: 96; height: 96
            anchors.horizontalCenter: parent.horizontalCenter
            Rectangle {
                anchors.centerIn: parent
                width: 118; height: 118; radius: Theme.r(59)
                id: authRing
                color: "transparent"
                border.width: 4
                border.color: owner.failed ? Theme.coral : owner.busy ? Theme.lime : Theme.accent
                Behavior on border.color { ColorAnimation { duration: Theme.fast } }
                opacity: 0.9
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: owner.failed ? Theme.coral : owner.busy ? Theme.lime : Theme.accent; shadowBlur: 1.0; shadowVerticalOffset: 0 }
                SequentialAnimation on scale {
                    running: Theme.animate; loops: Animation.Infinite
                    NumberAnimation { to: owner.busy ? 1.12 : 1.04; duration: owner.busy ? 380 : 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: owner.busy ? 380 : 1800; easing.type: Easing.InOutSine }
                }
            }
            GlossOrb {
                anchors.fill: parent
                color: Theme.mint; color2: Theme.teal
                image: UserInfo.face
                glyph: UserInfo.face ? "" : "󰀄"; glyphSize: 46
                sound: ""; halo: false
            }
        }
        Label {
            id: who
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: avatar.bottom; anchors.topMargin: 18
            text: UserInfo.name
            color: surface.ink
            display: true; size: 22; font.weight: Font.Bold
        }
        Rectangle {
            id: field
            anchors.top: who.bottom; anchors.topMargin: 14
            anchors.horizontalCenter: parent.horizontalCenter
            width: 340; height: 50; radius: Theme.r(25)
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.42) * Theme.glassGloss) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, (0.16) * Theme.glassGloss) }
                GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.35) }
            }
            border.width: 1.5
            border.color: owner.failed ? Theme.coral : Qt.rgba(1, 1, 1, 0.85)
            // dots as little bubbles
            Row {
                anchors.centerIn: parent
                spacing: 8
                Repeater {
                    model: Math.min(owner.password.length, 18)
                    Rectangle {
                        width: 12; height: 12; radius: Theme.r(6)
                        gradient: Gradient {
                            GradientStop { position: 0; color: "white" }
                            GradientStop { position: 1; color: Theme.accent }
                        }
                        scale: 0
                        Component.onCompleted: scale = 1
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                    }
                }
            }
            // Caps Lock on: say so, before a password gets refused for it
            Label {
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                visible: LockKeys.caps
                text: "󰪛 Caps"; size: 12; font.weight: Font.Bold; color: Theme.sunGold
            }
            Label {
                anchors.centerIn: parent
                visible: owner.password.length === 0
                text: owner.busy ? "Checking…" : "Password"
                size: 15; color: surface.inkDim
            }
            GlossOrb {
                anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                width: 40; height: 40
                glyph: "󰁔"; glyphSize: 18
                sound: ""
                onClicked: owner.tryUnlock()
            }
            TextInput {
                id: input
                anchors.fill: parent
                opacity: 0
                echoMode: TextInput.Password
                focus: true
                text: owner.password
                onTextChanged: { owner.password = text; if (text.length) owner.failed = false }
                Keys.onReturnPressed: owner.tryUnlock()
                Keys.onEnterPressed: owner.tryUnlock()
                Keys.onEscapePressed: { owner.password = ""; if (owner.preview) owner.preview = false }
                Component.onCompleted: forceActiveFocus()
            }
        }
        Label {
            id: msg
            anchors.top: field.bottom; anchors.topMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            text: owner.message
            size: 13; color: owner.failed ? "#FFD0C8" : surface.inkDim
        }
        // the login screen: which desktop to start, like GDM's gear menu
        Item {
            id: sessionPick
            readonly property var list: surface.greeter && owner.sessions ? owner.sessions : []
            readonly property bool open: owner.sessionMenu === true
            visible: list.length > 1
            z: 5
            anchors.top: msg.bottom; anchors.topMargin: 14
            anchors.horizontalCenter: parent.horizontalCenter
            width: pill.width; height: pill.height
            Rectangle {
                id: pill
                width: pillRow.implicitWidth + 30; height: 34; radius: Theme.r(17)
                color: Qt.rgba(1, 1, 1, pillMouse.containsMouse || sessionPick.open ? 0.24 : 0.13)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
                Behavior on color { ColorAnimation { duration: 140 } }
                Row {
                    id: pillRow
                    anchors.centerIn: parent
                    spacing: 8
                    Label { text: "󰍹"; size: 15; color: surface.ink; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: owner.picked ? owner.picked.name : "Desktop"; size: 13; color: surface.ink; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: sessionPick.open ? "󰅃" : "󰅀"; size: 13; color: surface.inkDim; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { id: pillMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { owner.sessionMenu = !sessionPick.open; input.forceActiveFocus() } }
            }
            // the list opens below, clear of the password field
            Rectangle {
                visible: sessionPick.open
                z: 10
                anchors.top: pill.bottom; anchors.topMargin: 8
                anchors.horizontalCenter: pill.horizontalCenter
                width: Math.max(220, choices.implicitWidth + 16); height: choices.implicitHeight + 16
                radius: Theme.r(16)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.30) }
                    GradientStop { position: 1; color: Theme.alpha(Theme.ocean, 0.75) }
                }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
                Column {
                    id: choices
                    anchors.centerIn: parent
                    spacing: 2
                    Repeater {
                        model: sessionPick.list
                        Rectangle {
                            required property var modelData
                            readonly property bool on: owner.picked && owner.picked.id === modelData.id
                            width: Math.max(204, choiceRow.implicitWidth + 24); height: 34; radius: Theme.r(11)
                            color: on ? Theme.alpha(Theme.accent, 0.55) : choiceMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                            Row {
                                id: choiceRow
                                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                spacing: 8
                                Label { text: parent.parent.on ? "󰄬" : " "; size: 13; color: surface.ink; width: 14 }
                                Label { text: parent.parent.modelData.name; size: 13; color: surface.ink }
                            }
                            MouseArea { id: choiceMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { owner.pickSession(parent.modelData.id); owner.sessionMenu = false; input.forceActiveFocus() } }
                        }
                    }
                }
            }
        }
    }

    // bottom-left: now playing; bottom-right: battery
    Item {
        anchors { left: parent.left; bottom: parent.bottom; margins: 36; bottomMargin: 146 }   // above the power orbs
        width: 380; height: 150
        visible: !surface.greeter && Media.player !== null
        MediaCard { anchors.fill: parent }
    }
    // restart and shut down, bottom left. Under the lock your windows are still
    // open, so there it takes a second click (and the preview does nothing)
    Row {
        id: powerOrbs
        property string armed: ""
        Timer { id: disarm; interval: 4000; onTriggered: powerOrbs.armed = "" }
        function press(cmd) {
            if (!surface.greeter && armed !== cmd) { armed = cmd; disarm.restart(); return }
            armed = ""
            if (surface.greeter || Session.locked) Quickshell.execDetached(["systemctl", cmd])
        }
        anchors { left: parent.left; bottom: parent.bottom; margins: 40 }
        spacing: 18
        Repeater {
            model: [{ g: 0xF0709, t: "Restart", cmd: "reboot" }, { g: 0xF0425, t: "Shut down", cmd: "poweroff" }]
            Column {
                required property var modelData
                spacing: 6
                GlossOrb {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 52; height: 52
                    color: Theme.accent; color2: Theme.teal
                    glyph: String.fromCodePoint(parent.modelData.g); glyphSize: 22
                    sound: ""; halo: false
                    onClicked: powerOrbs.press(parent.modelData.cmd)
                }
                Label { anchors.horizontalCenter: parent.horizontalCenter; size: 12
                        readonly property bool armed: powerOrbs.armed === parent.modelData.cmd
                        text: armed ? "Click again" : parent.modelData.t; color: armed ? Theme.sunGold : surface.inkDim }
            }
        }
    }
    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 40 }
        spacing: 16
        visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100) + "%"
            display: true; size: 22; font.weight: Font.Bold
            color: surface.ink
        }
        GlossOrb {
            width: 56; height: 56
            readonly property real p: UPower.displayDevice ? UPower.displayDevice.percentage : 0
            color: p < 0.2 ? Theme.coral : p < 0.5 ? Theme.accent : Theme.lime
            color2: Theme.teal
            glyph: p > 0.9 ? "󰁹" : p > 0.6 ? "󰂀" : p > 0.3 ? "󰁾" : "󰁻"
            glyphSize: 26; sound: ""; halo: false
        }
    }
    SystemClock { id: clock; precision: SystemClock.Seconds }
}
