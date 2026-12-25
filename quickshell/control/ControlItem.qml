import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// One thing in the control center, by its id (control/ControlItems.js lists
// them). Only what you've placed is made. Each fits itself to its width: a
// quarter, half or all of the panel.
Loader {
    id: host
    required property string cid
    sourceComponent: ({ wifi: wifi, bluetooth: bluetooth, dnd: dnd, sounds: sounds, power: power, gadgets: gadgets, effects: effects,
        nightLight: nightLight, keepAwake: keepAwake, screenshot: screenshot, record: record, microphone: microphone,
        wallpaper: wallpaper, clipboard: clipboard, volume: volume, brightness: brightness, media: media,
        notifications: notifications, wifiList: wifiList, btList: btList })[cid] || null

    // ── tiles ───────────────────────────────────────────────────────────
    Component {
        id: wifi
        AquaToggle {
            short: "Wi-Fi"
            glyph: Net.glyph; label: "Wi-Fi"
            sublabel: Net.kind === "ethernet" ? "Ethernet" : Net.connected ? Net.ssid : Net.wifiEnabled ? "Not connected" : "Off"
            checked: Net.wifiEnabled
            onToggled: Net.setWifi(!Net.wifiEnabled)
            expandable: true; expanded: Ui.wifiList
            onExpand: { Ui.wifiList = !Ui.wifiList; if (Ui.wifiList) { Ui.btList = false; Net.scan() } }
            onPressAndHold: expand()
        }
    }
    Component {
        id: bluetooth
        AquaToggle {
            short: "Bluetooth"
            readonly property var ad: Bluetooth.defaultAdapter
            glyph: ad && ad.enabled ? "󰂯" : "󰂲"; label: "Bluetooth"
            sublabel: !ad ? "No adapter" : ad.enabled ? (Bluetooth.devices.values.filter(d => d.connected).map(d => d.name)[0] || "On") : "Off"
            checked: ad ? ad.enabled : false
            onToggled: if (ad) ad.enabled = !ad.enabled
            expandable: true; expanded: Ui.btList
            onExpand: { Ui.btList = !Ui.btList; if (Ui.btList) { Ui.wifiList = false; BluetoothService.setEnabled(true) } }
            onPressAndHold: expand()
        }
    }
    Component {
        id: dnd
        AquaToggle {
            short: "Quiet"
            glyph: Ui.dnd ? "󰂛" : "󰂚"; label: "Do not disturb"
            sublabel: Ui.dnd ? "Bubbles held" : "Bubbles on"
            checked: Ui.dnd; onColor: Theme.sky
            onToggled: Ui.dnd = !Ui.dnd
        }
    }
    Component {
        id: sounds
        AquaToggle {
            short: "Sounds"
            glyph: Config.data.sounds ? "󰋋" : "󰟎"; label: "Sounds"
            sublabel: Config.data.sounds ? "Glass & water" : "Silent"
            checked: Config.data.sounds; onColor: Theme.mint
            onToggled: Config.set("sounds", !Config.data.sounds)
        }
    }
    Component {
        id: power
        AquaToggle {
            short: "Power"
            readonly property var prof: PowerProfiles.profile
            glyph: prof === PowerProfile.Performance ? "󰓅" : prof === PowerProfile.PowerSaver ? "󰌪" : "󰾅"
            label: "Power mode"
            sublabel: prof === PowerProfile.Performance ? "Performance" : prof === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
            checked: prof !== PowerProfile.Balanced; onColor: Theme.lime
            onToggled: PowerProfiles.profile = prof === PowerProfile.Balanced ? PowerProfile.PowerSaver
                : prof === PowerProfile.PowerSaver && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.Balanced
        }
    }
    Component {
        id: gadgets
        AquaToggle {
            short: "Gadgets"
            glyph: "󰖲"; label: "Gadgets"
            sublabel: Ui.gadgets ? "On the desktop" : "Hidden"
            checked: Ui.gadgets; onColor: Theme.aqua
            onToggled: Ui.gadgets = !Ui.gadgets
        }
    }
    Component {
        id: effects
        AquaToggle {
            readonly property string level: Theme.perf
            short: ({ eco: "Reduced", balanced: "Standard", max: "Full" })[level]
            glyph: level === "eco" ? "󰊴" : "󰙴"; label: "Effects"
            sublabel: Theme.reducedByPower ? (width < 250 ? "Reduced" : "Reduced while the computer is in Power saver")
                : width < 250 ? short
                : level === "eco" ? "Reduced · the most left for games and apps"
                : level === "max" ? "Full · everything moves, behind windows too" : "Standard · the wallpaper moves behind windows"
            checked: level !== "balanced"; onColor: level === "eco" ? Theme.teal : Theme.sky
            onToggled: if (Theme.reducedByPower) pressAndHold(); else Config.nextEffects()
            onPressAndHold: { Ui.control = false; Ui.openSettings("general", 0, Theme.reducedByPower ? "ecoOnPowerSaver" : "performance") }
        }
    }
    Component {
        id: nightLight
        AquaToggle {
            short: "Night"
            glyph: "󰖔"; label: "Night light"
            sublabel: NightLight.summary
            checked: NightLight.enabled; onColor: Theme.coral
            onToggled: NightLight.toggle()
            onPressAndHold: { Ui.control = false; Ui.openSettings("display") }
        }
    }
    Component {
        id: keepAwake
        AquaToggle {
            short: "Awake"
            glyph: "󰅶"; label: "Keep awake"
            sublabel: Session.keepAwake ? "No sleep or lock" : "Off"
            checked: Session.keepAwake; onColor: Theme.lime
            onToggled: Session.keepAwake = !Session.keepAwake
        }
    }
    Component {
        id: screenshot
        AquaToggle {
            short: "Shot"
            glyph: Recorder.gCamera; label: "Screenshot"
            sublabel: "An area, a screen or a window"
            checked: false; onColor: Theme.sky
            onToggled: { Ui.control = false; Recorder.pick("shot", 380) }
        }
    }
    Component {
        id: record
        AquaToggle {
            short: "Record"
            glyph: Recorder.active ? Recorder.gRecord : Recorder.gVideo; label: "Record screen"
            sublabel: Recorder.state === "recording" ? Recorder.fmt(Recorder.elapsed) + " · tap to stop"
                    : Recorder.state === "saving" ? "Saving…" : "An area or everything"
            checked: Recorder.active; onColor: Theme.coral
            onToggled: {
                if (Recorder.state === "recording") Recorder.stop()
                else if (Recorder.state === "idle") { Ui.control = false; Recorder.pick("record", 300) }
            }
        }
    }
    Component {
        id: microphone
        AquaToggle {
            short: "Mic"
            glyph: Audio.inputMuted ? "󰍭" : "󰍬"; label: "Microphone"
            sublabel: Audio.source === null ? "None found" : Audio.inputMuted ? "Muted" : "On"
            checked: Audio.source !== null && !Audio.inputMuted; onColor: Theme.mint
            onToggled: Audio.toggleInputMute()
        }
    }
    Component {
        id: wallpaper
        AquaToggle {
            short: "Wallpaper"
            glyph: "󰸉"; label: "Next wallpaper"
            sublabel: "Hold to choose one"
            onToggled: Wallpapers.next()
            onPressAndHold: { Ui.control = false; Ui.openSettings("appearance", 0, "wallpaper") }
        }
    }
    Component {
        id: clipboard
        AquaToggle {
            short: "Clipboard"
            glyph: "󰅌"; label: "Clipboard"
            sublabel: "What you copied"
            onToggled: { Ui.control = false; Ui.launcherPrefill = ";"; Ui.launcher = true }
        }
    }

    // ── panels ──────────────────────────────────────────────────────────
    Component {
        id: volume
        GlassPanel {
            id: sliders
            implicitHeight: sliderCol.implicitHeight + 28
            Behavior on implicitHeight { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
            radius: Theme.r(22); shadow: false; deep: true
            clip: true
            property bool mixer: false
            readonly property bool half: width < 250      // room for the slider only
            onHalfChanged: if (half) mixer = false
            readonly property bool hasApps: Audio.apps.length > 0
            ColumnLayout {
                id: sliderCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    AquaSlider {
                        Layout.fillWidth: true
                        glyph: Audio.glyph
                        value: Math.min(1, Audio.volume)
                        onMoved: v => Audio.setVolume(v)
                    }
                    // per-app volumes, when something's playing
                    MiniKey {
                        visible: sliders.hasApps && !sliders.half
                        glyph: "󰎆"; on: sliders.mixer
                        onClicked: sliders.mixer = !sliders.mixer
                    }
                    // the microphone
                    MiniKey {
                        visible: Audio.source !== null && !sliders.half
                        glyph: Audio.inputMuted ? "󰍭" : "󰍬"; danger: Audio.inputMuted
                        onClicked: Audio.toggleInputMute()
                    }
                }
                // the mixer: one row per app playing sound
                Repeater {
                    model: sliders.mixer ? Audio.apps : []
                    RowLayout {
                        id: appRow
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        spacing: 8
                        Image {
                            Layout.preferredWidth: 22; Layout.preferredHeight: 22; sourceSize: Qt.size(44, 44)
                            source: Quickshell.iconPath(Audio.appIcon(appRow.modelData), "audio-volume-high")
                        }
                        Label {
                            Layout.preferredWidth: 86
                            text: Audio.appName(appRow.modelData); size: 12; elide: Text.ElideRight
                        }
                        AquaSlider {
                            Layout.fillWidth: true
                            fill: Theme.mint
                            value: appRow.modelData.audio ? Math.min(1, appRow.modelData.audio.volume) : 0
                            opacity: appRow.modelData.audio && appRow.modelData.audio.muted ? 0.45 : 1
                            onMoved: v => Audio.setAppVolume(appRow.modelData, v)
                        }
                        MiniKey {
                            glyph: appRow.modelData.audio && appRow.modelData.audio.muted ? "󰝟" : "󰕾"
                            on: appRow.modelData.audio && appRow.modelData.audio.muted
                            onClicked: Audio.toggleAppMute(appRow.modelData)
                        }
                    }
                }
            }
        }
    }
    Component {
        id: brightness
        GlassPanel {
            implicitHeight: 62
            radius: Theme.r(22); shadow: false; deep: true
            AquaSlider {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                glyph: "󰃠"
                fill: Theme.sunGold
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
        }
    }
    Component { id: media; MediaCard {} }
    Component {
        id: notifications
        ColumnLayout {
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Notifications"; size: 14; font.weight: Font.Bold; Layout.fillWidth: true; Layout.leftMargin: Ui.controlEdit ? 32 : 0 }
                Label {
                    text: Notifs.history.length ? "Clear all" : ""
                    size: 12; color: Theme.ice
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sound.play("bubble"); Notifs.clear() } }
                }
            }
            Label {
                visible: Notifs.history.length === 0
                text: "All calm. No bubbles."
                size: 12; color: Theme.textDim
                Layout.alignment: Qt.AlignHCenter
            }
            Repeater {
                model: Ui.controlEdit ? Notifs.history.slice(0, 1) : Notifs.history     // short, while you move things about
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: nrow.implicitHeight + 20
                    radius: Theme.r(18)
                    color: Qt.rgba(1, 1, 1, 0.12)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                    RowLayout {
                        id: nrow
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        spacing: 10
                        Image {
                            Layout.preferredWidth: 28; Layout.preferredHeight: 28
                            Layout.alignment: Qt.AlignTop
                            source: modelData.image || Quickshell.iconPath(modelData.icon || "dialog-information", "dialog-information")
                            sourceSize: Qt.size(56, 56)
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label { text: modelData.summary; size: 13; font.weight: Font.DemiBold; Layout.fillWidth: true }
                            Label { text: modelData.body; size: 11; color: Theme.textDim; textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 3; Layout.fillWidth: true; visible: text.length > 0 }
                            Label { text: (modelData.app || "") + " · " + Qt.formatTime(new Date(modelData.time), "h:mm"); size: 10; color: Theme.textDim }
                        }
                        Glyph {
                            text: "󰅖"; size: 14; color: Theme.textDim
                            Layout.alignment: Qt.AlignTop
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("bubble"); Notifs.dismiss(modelData) } }
                        }
                    }
                }
            }
        }
    }

    // ── the pickers the Wi-Fi and Bluetooth tiles open ──────────────────
    Component {
        id: wifiList
        ColumnLayout {
            id: wifiBox
            spacing: 4
            property string asking: ""          // ssid whose password row is open
            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Label { text: !Net.wifiEnabled ? "Wi-Fi is off" : Net.scanning ? "Looking for networks…" : "Networks"
                        size: 12; color: Theme.textDim; Layout.fillWidth: true }
                Label {
                    text: "Rescan"; size: 12; color: Theme.ice; visible: Net.wifiEnabled && !Net.scanning
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: Net.scan() }
                }
                Label {
                    text: "All settings ›"; size: 12; color: Theme.aqua
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: { Ui.control = false; Ui.openSettings("connections") } }
                }
            }
            Label { visible: Net.error.length > 0; text: Net.error; size: 12; color: Theme.coral
                    wrapMode: Text.Wrap; Layout.fillWidth: true }
            Repeater {
                model: Net.wifiEnabled ? Net.networks : []
                Rectangle {
                    id: netRow
                    required property var modelData
                    readonly property bool known: Net.known.indexOf(modelData.ssid) >= 0
                    // nmcli's in-use mark is often blank when several access
                    // points share a name, so the active connection decides
                    readonly property bool active: modelData.active || (Net.kind === "wifi" && Net.ssid === modelData.ssid)
                    readonly property bool asking: wifiBox.asking === modelData.ssid
                    readonly property bool busy: Net.connecting === modelData.ssid
                    Layout.fillWidth: true
                    implicitHeight: 38 + (asking ? 46 : 0)
                    Behavior on implicitHeight { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
                    clip: true
                    radius: Theme.r(19)
                    color: active ? Theme.alpha(Theme.accent, 0.45) : rowMa.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.1)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                    RowLayout {
                        x: 14; width: parent.width - 28; height: 38
                        spacing: 10
                        Glyph { text: netRow.modelData.signal > 66 ? "󰤨" : netRow.modelData.signal > 33 ? "󰤥" : "󰤟"; size: 16 }
                        Label { text: netRow.modelData.ssid; size: 13; Layout.fillWidth: true; elide: Text.ElideRight }
                        Label { text: netRow.busy ? "Joining…" : netRow.active ? "Connected" : netRow.known ? "Saved" : ""
                                size: 11; color: Theme.textDim; visible: text.length > 0 }
                        Glyph { text: netRow.modelData.secure ? "󰌾" : ""; size: 12; color: Theme.textDim }
                    }
                    MouseArea {
                        id: rowMa
                        width: parent.width; height: 38
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const n = netRow.modelData
                            Sound.play("toggle")
                            if (netRow.active) return          // already on it: a stray click mustn't disconnect
                            if (n.secure && !netRow.known) { wifiBox.asking = netRow.asking ? "" : n.ssid; return }
                            wifiBox.asking = ""
                            Net.connect(n.ssid, "", n.security)
                        }
                    }
                    RowLayout {
                        visible: netRow.asking
                        x: 10; y: 40; width: parent.width - 20; height: 38
                        spacing: 8
                        AquaField {
                            id: pw
                            Layout.fillWidth: true
                            placeholder: "Password"
                            echoMode: TextInput.Password
                            onAccepted: join.clicked()
                        }
                        Pill {
                            id: join
                            text: "Join"; on: pw.text.length >= 8
                            onClicked: if (pw.text.length >= 8) {
                                Net.connect(netRow.modelData.ssid, pw.text, netRow.modelData.security)
                                pw.text = ""; wifiBox.asking = ""
                            }
                        }
                    }
                    onAskingChanged: if (asking) pw.focusInput()
                }
            }
        }
    }
    Component {
        id: btList
        ColumnLayout {
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                Label { text: BluetoothService.scanning ? "Searching for devices…" : "Devices"; size: 12; color: Theme.textDim; Layout.fillWidth: true }
                Label {
                    text: "All settings ›"; size: 12; color: Theme.aqua
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.openSettings("connections", 1) }
                }
            }
            BluetoothPrompt { Layout.fillWidth: true }
            Label { visible: BluetoothService.connected.length + BluetoothService.paired.length + BluetoothService.nearby.length === 0
                text: "Nothing nearby yet. Put your device in pairing mode."; size: 12; color: Theme.textDim }
            Repeater {
                model: BluetoothService.connected.concat(BluetoothService.paired, BluetoothService.nearby).slice(0, 10)
                BluetoothDeviceRow { required property var modelData; device: modelData; compact: true; Layout.fillWidth: true }
            }
        }
    }
}
