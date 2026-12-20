import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Niri
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// The top bar: a floating glass shelf. The AQUA orb deliberately overhangs
// it (like the start orb of the era), workspaces are glowing spheres.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "aqua-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    implicitHeight: 64
    exclusiveZone: 56
    color: "transparent"

    readonly property int barH: 44
    readonly property int margin: 8

    // compositor blur only behind the glass itself
    BackgroundEffect.blurRegion: Region {
        x: glass.x; y: glass.y; width: glass.width; height: glass.height; radius: glass.radius
    }
    mask: Region { item: hit }
    Item { id: hit; x: 0; y: 0; width: bar.width; height: bar.margin + bar.barH + 8 }

    GlassPanel {
        id: glass
        x: bar.margin + 30; y: bar.margin
        width: bar.width - x - bar.margin
        height: bar.barH
        radius: Theme.r(bar.barH / 2)
    }

    // ---- left ----
    // the big orb launcher
    GlossOrb {
        id: orb
        x: bar.margin; y: 2
        width: 58; height: 58
        color: Theme.accent; color2: Theme.ocean
        active: Ui.launcher
        sound: "swoosh"
        onClicked: Ui.launcher = !Ui.launcher
        onRightClicked: Ui.control = !Ui.control
        // spinning light ring
        Canvas {
            id: ring
            anchors.fill: parent
            property real a: 0
            onPaint: {
                const c = getContext("2d"); c.reset()
                const r = width / 2 - 3
                const g = c.createConicalGradient(width / 2, height / 2, a)
                g.addColorStop(0, "rgba(255,255,255,0.95)"); g.addColorStop(0.18, "rgba(185,237,115,0.0)")
                g.addColorStop(0.5, "rgba(255,255,255,0.0)"); g.addColorStop(0.62, "rgba(121,217,176,0.8)"); g.addColorStop(0.8, "rgba(255,255,255,0.0)")
                c.strokeStyle = g; c.lineWidth = 2.2
                c.beginPath(); c.arc(width / 2, height / 2, r, 0, Math.PI * 2); c.stroke()
            }
            NumberAnimation on a { from: 0; to: Math.PI * 2; duration: 6000; loops: Animation.Infinite; running: Theme.ambient }
            onAChanged: requestPaint()
        }
        // the AQUA mark: a droplet/leaf
        Glyph {
            anchors.centerIn: parent
            text: "󰖌"
            size: 28
            scale: orb.hovered ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast } }
        }
    }

    RowLayout {
        id: leftRow
        anchors { left: glass.left; leftMargin: 36; verticalCenter: glass.verticalCenter }
        spacing: 14

        Workspaces { id: wsRow; screenName: bar.screen ? bar.screen.name : "" }

        // focused window
        Rectangle {
            Layout.preferredHeight: 30
            readonly property real room: clockPill.x - leftRow.x - wsRow.width - 40
            visible: room > 60 && Niri.focusedWindow
            Layout.preferredWidth: Math.max(0, Math.min(360, titleRow.implicitWidth + 24, room))
            clip: true
            radius: Theme.r(15)
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
            Row {
                id: titleRow
                anchors.centerIn: parent
                spacing: 8
                Image {
                    width: 18; height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    source: Niri.focusedWindow ? Quickshell.iconPath(AppIcons.icon(Niri.focusedWindow.appId), "application-x-executable") : ""
                    sourceSize: Qt.size(36, 36)
                }
                Label {
                    text: Niri.focusedWindow ? Niri.focusedWindow.title : ""
                    width: Math.min(implicitWidth, parent.parent.width - 50)
                    size: 12
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    // ---- centre: clock + weather capsule ----
    Rectangle {
        id: clockPill
        anchors.horizontalCenter: glass.horizontalCenter
        anchors.verticalCenter: glass.verticalCenter
        height: 36
        width: clockRow.implicitWidth + 32
        radius: Theme.r(18)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (clockMa.containsMouse ? 0.45 : 0.32) * Theme.glassGloss) }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, (0.10) * Theme.glassGloss) }
            GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.35) }
        }
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
        Row {
            id: clockRow
            anchors.centerIn: parent
            spacing: 12
            Label {
                text: Qt.formatDateTime(clock.date, Config.data.use24h ? "HH:mm" : "h:mm")
                display: true; size: 20; font.weight: Font.Bold
                anchors.verticalCenter: parent.verticalCenter
            }
            Label {
                visible: !Config.data.use24h
                text: Qt.formatDateTime(clock.date, "AP")
                size: 10; font.weight: Font.Bold; color: Theme.textDim
                anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -4
            }
            Rectangle { width: 1; height: 20; color: Qt.rgba(1, 1, 1, 0.4); anchors.verticalCenter: parent.verticalCenter }
            Label {
                text: Qt.formatDateTime(clock.date, "ddd d MMM")
                size: 13; anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle { width: 1; height: 20; color: Qt.rgba(1, 1, 1, 0.4); anchors.verticalCenter: parent.verticalCenter; visible: Weather.ready }
            Row {
                visible: Weather.ready
                spacing: 5
                anchors.verticalCenter: parent.verticalCenter
                Glyph {
                    text: Weather.glyph; size: 18
                    color: Weather.kind === "sun" ? Theme.sunGold : Theme.ice
                    SequentialAnimation on rotation {
                        running: Weather.kind === "sun" && Theme.ambient; loops: Animation.Infinite
                        NumberAnimation { from: 0; to: 360; duration: 24000 }
                    }
                }
                Label { text: Weather.temp; size: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        MouseArea {
            id: clockMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { Sound.play("toggle"); Ui.calendar = !Ui.calendar }
        }
        SystemClock { id: clock; precision: SystemClock.Seconds }
    }

    // ---- right ----
    RowLayout {
        anchors { right: glass.right; rightMargin: 8; verticalCenter: glass.verticalCenter }
        spacing: 6

        // now playing
        Rectangle {
            visible: Media.player !== null
            Layout.preferredHeight: 30
            Layout.preferredWidth: Math.min(260, mediaRow.implicitWidth + 20)
            radius: Theme.r(15)
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
            clip: true
            Row {
                id: mediaRow
                anchors.verticalCenter: parent.verticalCenter
                x: 10
                spacing: 8
                Spectrum { width: 22; height: 16; bars: 5; anchors.verticalCenter: parent.verticalCenter }
                Label {
                    text: Media.title + (Media.artist ? "  ·  " + Media.artist : "")
                    size: 12; width: Math.min(implicitWidth, 200)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Media.toggle()
                onWheel: w => w.angleDelta.y > 0 ? Media.prev() : Media.next() }
        }

        // system tray
        Repeater {
            model: SystemTray.items
            Item {
                id: trayItem
                required property var modelData
                // nm-applet's icon duplicates AQUA's own Wi-Fi orb, and under
                // niri its click does nothing. It keeps running for the
                // password prompts of enterprise networks; only the icon goes.
                visible: ["nm-applet", "blueman", "blueman-applet"].indexOf(modelData.id) < 0
                Layout.preferredWidth: 26; Layout.preferredHeight: 26
                Rectangle {
                    anchors.fill: parent; radius: Theme.r(13)
                    color: trayMa.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : "transparent"
                    border.width: trayMa.containsMouse ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.6)
                }
                Image {
                    anchors.centerIn: parent
                    width: 18; height: 18
                    source: trayItem.modelData.icon
                    sourceSize: Qt.size(36, 36)
                    scale: trayMa.containsMouse ? 1.15 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast } }
                }
                MouseArea {
                    id: trayMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: m => {
                        const it = trayItem.modelData
                        if (m.button === Qt.LeftButton && !it.onlyMenu) it.activate()
                        else if (m.button === Qt.MiddleButton) it.secondaryActivate()
                        else if (it.hasMenu) {
                            const p = trayItem.mapToItem(null, 0, trayItem.height + 10)
                            it.display(bar, p.x, p.y)
                        }
                    }
                    onWheel: w => trayItem.modelData.scroll(w.angleDelta.y, false)
                }
            }
        }

        // screen recording: a blinking light and the time; click to stop
        Rectangle {
            id: recPill
            visible: Recorder.active
            Layout.preferredHeight: 30
            Layout.preferredWidth: recRow.implicitWidth + 24
            radius: Theme.r(15)
            gradient: Gradient {
                GradientStop { position: 0; color: recMa.containsMouse ? "#FF9C8C" : "#FF7A66" }
                GradientStop { position: 0.5; color: "#E8483A" }
                GradientStop { position: 1; color: "#A82A22" }
            }
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.75)
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                height: parent.height * 0.45; radius: Theme.r(13)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.55) * Theme.glassGloss) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.04) * Theme.glassGloss) }
                }
            }
            Row {
                id: recRow
                anchors.centerIn: parent
                spacing: 7
                Rectangle {
                    width: 10; height: 10; radius: Theme.r(5); color: "white"
                    anchors.verticalCenter: parent.verticalCenter
                    // it says "recording", so it blinks even in Eco
                    SequentialAnimation on opacity {
                        running: Recorder.state === "recording"; loops: Animation.Infinite
                        NumberAnimation { to: 0.25; duration: 650 }
                        NumberAnimation { to: 1; duration: 650 }
                    }
                }
                Label {
                    text: Recorder.state === "saving" ? "Saving…" : Recorder.fmt(Recorder.elapsed)
                    size: 13; font.weight: Font.DemiBold; color: Theme.text
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: recMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Recorder.stop()
            }
        }

        Item { Layout.preferredWidth: 4 }

        StatusOrb { glyph: Net.glyph; tip: Net.connected ? Net.ssid : "Offline"; onClicked: Ui.control = !Ui.control }
        StatusOrb {
            glyph: Audio.glyph
            tip: Math.round(Audio.volume * 100) + "%"
            onClicked: Audio.toggleMute()
            onWheel: up => Audio.setVolume(Audio.volume + (up ? 0.05 : -0.05))
        }
        BatteryCapsule { visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery }
        StatusOrb {
            glyph: Ui.dnd ? "󰂛" : "󰂚"
            badge: Notifs.unread
            onClicked: Ui.control = !Ui.control
        }
        GlossOrb {
            Layout.preferredWidth: 32; Layout.preferredHeight: 32
            color: Theme.mint; color2: Theme.teal
            glyph: "󰕮"; glyphSize: 15
            active: Ui.control
            sound: "swoosh"
            onClicked: Ui.control = !Ui.control
        }
    }
}
