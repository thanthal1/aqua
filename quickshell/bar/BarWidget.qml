import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// One of the bar's widgets, by id (bar/BarWidgets.js lists them). It hides
// itself when it has nothing to show (no media playing, no battery…).
Item {
    id: w
    required property string wid
    required property var host           // the bar's window: tray menus open from it
    readonly property bool shows: ({
        window: Niri.focusedWindow !== null,
        media: Media.player !== null,
        recording: Recorder.active,
        battery: UPower.displayDevice !== null && UPower.displayDevice.isLaptopBattery,
        bluetooth: BluetoothService.available,
        brightness: Brightness.available,
        microphone: Audio.source !== null,
        taskbar: Niri.windows.values.length > 0,
        tray: SystemTray.items.values.length > 0,
        keyboard: Niri.layouts.length > 1 || LockKeys.caps
    })[wid] ?? true
    visible: shows && loader.status === Loader.Ready
    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0
    // the window title gives way when the bar is crowded
    Layout.fillWidth: wid === "window"
    Layout.minimumWidth: wid === "window" ? 0 : implicitWidth
    Layout.maximumWidth: wid === "window" ? 360 : implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    Layout.alignment: Qt.AlignVCenter
    readonly property int pillH: Math.min(30, Ui.barH - 12)

    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent: ({
            workspaces: workspaces, window: windowTitle, taskbar: taskbar, clock: clock, media: media,
            tray: tray, recording: recording, network: network, bluetooth: bluetooth, volume: volume,
            microphone: microphone, brightness: brightness, battery: battery, nightLight: nightLight,
            keepAwake: keepAwake, powerProfile: powerProfile, system: system, notifications: notifications,
            screenshot: screenshot, launcher: launcher, power: power, control: control, keyboard: keyboard
        })[w.wid] ?? null
    }

    // ── the widgets ─────────────────────────────────────────────────────
    // the keyboard layout (click: the next one) and Caps Lock
    Component {
        id: keyboard
        Rectangle {
            implicitWidth: kbRow.implicitWidth + 20; implicitHeight: w.pillH
            radius: Theme.r(height / 2)
            color: kbMa.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.14)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Row {
                id: kbRow
                anchors.centerIn: parent; spacing: 6
                Label { visible: LockKeys.caps; text: "󰪛"; size: 15; color: Theme.sunGold; anchors.verticalCenter: parent.verticalCenter }
                Label { visible: Niri.layouts.length > 1; text: Niri.layoutShort; size: 13; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                id: kbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { Sound.play("toggle"); Niri.dispatch(["switch-layout", "next"]) }
            }
        }
    }
    Component { id: workspaces; Workspaces { screenName: w.host.screen ? w.host.screen.name : "" } }

    Component {
        id: windowTitle
        Rectangle {
            id: titlePill
            // from the text's own width, not the row's (that one depends on this)
            implicitWidth: 18 + 8 + Math.min(titleLabel.implicitWidth, 320) + 24; implicitHeight: w.pillH
            clip: true
            radius: Theme.r(15)
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
            opacity: width > 50 ? 1 : 0     // not visible: a hidden row measures 0 wide, and it never grows back
            Row {
                id: titleRow
                anchors.verticalCenter: parent.verticalCenter
                x: 12
                spacing: 8
                Image {
                    width: 18; height: 18
                    anchors.verticalCenter: parent.verticalCenter
                    source: Niri.focusedWindow ? Quickshell.iconPath(AppIcons.icon(Niri.focusedWindow.appId), "application-x-executable") : ""
                    sourceSize: Qt.size(36, 36)
                }
                Label {
                    id: titleLabel
                    text: Niri.focusedWindow ? Niri.focusedWindow.title : ""
                    width: Math.max(0, Math.min(implicitWidth, titlePill.width - 50))
                    elide: Text.ElideRight
                    size: 12
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    // open apps, one icon each (the dock's job, for those without a dock)
    Component {
        id: taskbar
        Row {
            id: tb
            spacing: 4
            readonly property var apps: {
                const seen = {}, out = []
                for (const x of Niri.windows.values) {
                    const id = x.appId || "?"
                    if (!seen[id]) { seen[id] = { appId: id, wins: [] }; out.push(seen[id]) }
                    seen[id].wins.push(x)
                }
                return out
            }
            Repeater {
                model: tb.apps
                Item {
                    id: tk
                    required property var modelData
                    readonly property bool focused: modelData.wins.some(x => x.focused)
                    width: Ui.barH - 12; height: width
                    Rectangle {
                        anchors.fill: parent; radius: Theme.r(width / 2 - 2)
                        color: tkMa.containsMouse || tk.focused ? Qt.rgba(1, 1, 1, tk.focused ? 0.32 : 0.22) : "transparent"
                        border.width: tk.focused ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.7)
                    }
                    Image {
                        anchors.centerIn: parent
                        width: parent.width - 8; height: width
                        source: Quickshell.iconPath(AppIcons.icon(tk.modelData.appId), "application-x-executable")
                        sourceSize: Qt.size(64, 64)
                        scale: tkMa.pressed ? 0.88 : tkMa.containsMouse ? 1.12 : 1
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.25 } }
                    }
                    // a bead per window, up to three
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -3 }
                        spacing: 2
                        Repeater {
                            model: Math.min(3, tk.modelData.wins.length)
                            Rectangle { width: 4; height: 4; radius: 2; color: tk.focused ? Theme.lime : "white" }
                        }
                    }
                    MouseArea {
                        id: tkMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const ws = tk.modelData.wins
                            const fi = ws.findIndex(x => x.focused)
                            Niri.dispatch(["focus-window", "--id", ws[(fi + 1) % ws.length].id.toString()])
                            Sound.play("bubble", 0.5)
                        }
                    }
                }
            }
        }
    }

    Component {
        id: clock
        Rectangle {
            implicitHeight: Math.min(36, Ui.barH - 8)
            implicitWidth: clockRow.implicitWidth + 32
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
                    text: Qt.formatDateTime(sysClock.date, Config.data.use24h ? "HH:mm" : "h:mm")
                    display: true; size: 20; font.weight: Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                }
                Label {
                    visible: !Config.data.use24h
                    text: Qt.formatDateTime(sysClock.date, "AP")
                    size: 10; font.weight: Font.Bold; color: Theme.textDim
                    anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -4
                }
                Rectangle { width: 1; height: 20; color: Qt.rgba(1, 1, 1, 0.4); anchors.verticalCenter: parent.verticalCenter }
                Label {
                    text: Qt.formatDateTime(sysClock.date, "ddd d MMM")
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
                onClicked: { Sound.play("toggle"); Ui.popupName = host.screen.name; Ui.calendar = !Ui.calendar }
            }
            SystemClock { id: sysClock; precision: SystemClock.Minutes }
        }
    }

    Component {
        id: media
        Rectangle {
            implicitHeight: w.pillH
            implicitWidth: Math.min(260, mediaRow.implicitWidth + 20)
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
                    size: 12; width: Math.min(implicitWidth, 200); elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Media.toggle()
                onWheel: e => e.angleDelta.y > 0 ? Media.prev() : Media.next() }
        }
    }

    Component {
        id: tray
        Row {
            spacing: 4
            Repeater {
                model: SystemTray.items
                Item {
                    id: trayItem
                    required property var modelData
                    // nm-applet's icon duplicates AQUA's own Wi-Fi orb, and under
                    // niri its click does nothing. It keeps running for the
                    // password prompts of enterprise networks; only the icon goes.
                    visible: ["nm-applet", "blueman", "blueman-applet"].indexOf(modelData.id) < 0
                    width: visible ? 26 : 0; height: 26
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
                                // below the bar, or above it when it's at the bottom
                                const p = trayItem.mapToItem(null, 0, Ui.barBottom ? -10 : trayItem.height + 10)
                                it.display(w.host, p.x, p.y)
                            }
                        }
                        onWheel: e => trayItem.modelData.scroll(e.angleDelta.y, false)
                    }
                }
            }
        }
    }

    // screen recording: a blinking light and the time; click to stop
    Component {
        id: recording
        Rectangle {
            implicitHeight: w.pillH
            implicitWidth: recRow.implicitWidth + 24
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
            MouseArea { id: recMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.stop() }
        }
    }

    Component {
        id: network
        StatusOrb {
            glyph: Net.glyph
            tip: Net.kind === "ethernet" ? "Ethernet" : Net.connected ? Net.ssid : Net.wifiEnabled ? "Not connected" : "Wi-Fi off"
            onClicked: { Ui.popupName = host.screen.name; Ui.btList = false; Ui.wifiList = true; Net.scan(); Ui.control = true }
            onRightClicked: Net.setWifi(!Net.wifiEnabled)
        }
    }
    Component {
        id: bluetooth
        StatusOrb {
            readonly property var names: Bluetooth.devices.values.filter(d => d.connected).map(d => d.name)
            glyph: BluetoothService.enabled ? (names.length ? "󰂱" : "󰂯") : "󰂲"
            on: names.length > 0; onColor: Theme.sky
            tip: !BluetoothService.enabled ? "Bluetooth off" : names.length ? names.join(", ") : "Bluetooth on"
            onClicked: { Ui.popupName = host.screen.name; Ui.wifiList = false; Ui.btList = true; BluetoothService.setEnabled(true); Ui.control = true }
            onRightClicked: BluetoothService.setEnabled(!BluetoothService.enabled)
        }
    }
    Component {
        id: volume
        StatusOrb {
            glyph: Audio.glyph
            tip: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
            onClicked: Audio.toggleMute()
            onRightClicked: { Ui.popupName = host.screen.name; Ui.control = !Ui.control }
            onWheel: up => Audio.setVolume(Audio.volume + (up ? 0.05 : -0.05))
        }
    }
    Component {
        id: microphone
        StatusOrb {
            glyph: Audio.inputMuted ? "󰍭" : "󰍬"
            on: Audio.inputMuted; onColor: Theme.coral
            tip: Audio.inputMuted ? "Microphone muted" : "Microphone " + Math.round(Audio.inputVolume * 100) + "%"
            onClicked: Audio.toggleInputMute()
            onWheel: up => Audio.setInputVolume(Audio.inputVolume + (up ? 0.05 : -0.05))
        }
    }
    Component {
        id: brightness
        StatusOrb {
            glyph: "󰃠"
            tip: "Brightness " + Math.round(Brightness.value * 100) + "%"
            onClicked: { Ui.popupName = host.screen.name; Ui.control = !Ui.control }
            onWheel: up => Brightness.set(Brightness.value + (up ? 0.05 : -0.05))
        }
    }
    Component { id: battery; BatteryCapsule {} }
    Component {
        id: nightLight
        StatusOrb {
            glyph: "󰖔"; on: NightLight.enabled; onColor: Theme.coral
            tip: "Night light: " + NightLight.summary
            onClicked: NightLight.toggle()
            onRightClicked: Ui.openSettings("display")
        }
    }
    Component {
        id: keepAwake
        StatusOrb {
            glyph: "󰅶"; on: Session.keepAwake
            tip: Session.keepAwake ? "Keeping awake · click to stop" : "Keep awake"
            onClicked: Session.keepAwake = !Session.keepAwake
        }
    }
    Component {
        id: powerProfile
        StatusOrb {
            readonly property var prof: PowerProfiles.profile
            glyph: prof === PowerProfile.Performance ? "󰓅" : prof === PowerProfile.PowerSaver ? "󰌪" : "󰾅"
            on: prof !== PowerProfile.Balanced; onColor: prof === PowerProfile.Performance ? Theme.coral : Theme.lime
            tip: prof === PowerProfile.Performance ? "Performance" : prof === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
            onClicked: PowerProfiles.profile = prof === PowerProfile.Balanced ? PowerProfile.PowerSaver
                : prof === PowerProfile.PowerSaver && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.Balanced
        }
    }
    Component {
        id: system
        Rectangle {
            implicitHeight: w.pillH
            implicitWidth: sysRow.implicitWidth + 22
            radius: Theme.r(15)
            color: Qt.rgba(1, 1, 1, 0.12)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
            Row {
                id: sysRow
                anchors.centerIn: parent
                spacing: 6
                Glyph { text: "󰍛"; size: 15; anchors.verticalCenter: parent.verticalCenter; color: Sys.cpu > 0.8 ? Theme.coral : Theme.text }
                Label { text: Math.round(Sys.cpu * 100) + "%"; size: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                Item { width: 4; height: 1 }
                Glyph { text: "󰘚"; size: 15; anchors.verticalCenter: parent.verticalCenter; color: Sys.mem > 0.85 ? Theme.coral : Theme.text }
                Label { text: Math.round(Sys.mem * 100) + "%"; size: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    Component {
        id: notifications
        StatusOrb {
            glyph: Ui.dnd ? "󰂛" : "󰂚"
            badge: Notifs.unread
            tip: Ui.dnd ? "Do not disturb · right-click to turn off" : Notifs.unread ? Notifs.unread + " unread" : "Notifications"
            onClicked: { Ui.popupName = host.screen.name; Ui.control = !Ui.control }
            onRightClicked: Ui.dnd = !Ui.dnd
        }
    }
    Component {
        id: screenshot
        StatusOrb { glyph: Recorder.gCamera; tip: "Screenshot"; onClicked: Recorder.pick("shot", 150) }
    }
    Component {
        id: launcher
        GlossOrb {
            implicitWidth: 32; implicitHeight: 32
            color: Theme.accent; color2: Theme.ocean
            glyph: "󰖌"; glyphSize: 16
            active: Ui.launcher
            sound: "swoosh"
            onClicked: Ui.launcher = !Ui.launcher
        }
    }
    Component {
        id: power
        GlossOrb {
            implicitWidth: 32; implicitHeight: 32
            color: Theme.coral; color2: "#B03A30"
            glyph: "󰐥"; glyphSize: 15
            active: Session.menu
            onClicked: { Ui.popupName = host.screen.name; Session.menu = true }
        }
    }
    Component {
        id: control
        GlossOrb {
            implicitWidth: 32; implicitHeight: 32
            color: Theme.mint; color2: Theme.teal
            glyph: "󰕮"; glyphSize: 15
            active: Ui.control
            sound: "swoosh"
            onClicked: { Ui.popupName = host.screen.name; Ui.control = !Ui.control }
        }
    }
}
