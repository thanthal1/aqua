import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Niri
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components

// The Aqua Control Center: a tall glass column that glides in from the
// right edge. Quick toggles, liquid sliders, now playing, Wi-Fi list,
// appearance (accent, glass clarity, motion, performance, time of day,
// pets & gadgets) and the notification history.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]
    visible: primary && (Ui.control || panel.x < w.width - 2)

    WlrLayershell.namespace: "aqua-control"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.control ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; right: true; left: true }
    color: "transparent"

    BackgroundEffect.blurRegion: Region {
        x: panel.x; y: panel.y; width: panel.width; height: panel.height; radius: Theme.r(32)
    }


    MouseArea { anchors.fill: parent; onClicked: Ui.control = false }

    GlassPanel {
        id: panel
        width: 420
        // under the bar; with the bar at the bottom, from the top corner
        y: Ui.barBottom ? 12 + Ui.frameT : Ui.barReach
        // as tall as what's in it, up to the screen's room (and clear of the dock)
        height: Math.min(w.height - y - Ui.dockReach - (Ui.barBottom ? Ui.barReach : 0), col.implicitHeight + 16 + 20 + 20)
        Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        x: Ui.control ? w.width - width - 12 - Ui.frameT : w.width + 30
        Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        radius: Theme.r(32)
        tint: Qt.rgba(0.78, 0.94, 1.0, 0.22 - Theme.clarity * 0.1)
        tintBottom: Theme.alpha(Theme.ocean, 0.5)

        MouseArea { anchors.fill: parent }   // swallow clicks
        Keys.onEscapePressed: Ui.control = false

        // The list scrolls inside the panel's rounded glass. It isn't cut off
        // in a straight line: it fades out over the top and bottom 22px, so
        // nothing shows a square corner against the round panel.
        Item {
            id: fadeMask
            anchors.fill: flick
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: Math.min(0.5, 22 / Math.max(1, fadeMask.height)); color: "white" }
                    GradientStop { position: Math.max(0.5, 1 - 22 / Math.max(1, fadeMask.height)); color: "white" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }
        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 18
            anchors.topMargin: 10; anchors.bottomMargin: 10
            contentHeight: col.implicitHeight + 16
            topMargin: 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool scrolls: contentHeight > height
            // its own lane, right of the content, never on top of it
            ScrollBar.vertical: ScrollBar {
                parent: flick.parent
                anchors { top: flick.top; bottom: flick.bottom; right: flick.right; rightMargin: -12
                          topMargin: 18; bottomMargin: 18 }
                width: 6
                policy: flick.scrolls ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }
            // the fade at the scroll edges. Its layer turns translucent white
            // into translucent grey, which dark glass wears well but light glass
            // (Zen, DORFic) doesn't: there, tiles must stay light under dark text
            layer.enabled: !Theme.lightGlass
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: fadeMask
                maskThresholdMin: 0.0
                maskSpreadAtMin: 1.0
            }

            ColumnLayout {
                id: col
                width: flick.width
                spacing: 14

                // header: user + battery + uptime
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    GlossOrb {
                        Layout.preferredWidth: 52; Layout.preferredHeight: 52
                        color: Theme.mint; color2: Theme.teal
                        image: UserInfo.face
                        glyph: UserInfo.face ? "" : "󰀄"; glyphSize: 26
                        sound: ""
                        onClicked: { Ui.control = false; Ui.openSettings("general") }
                    }
                    Column {
                        Layout.fillWidth: true
                        Label { text: UserInfo.name; display: true; size: 20; font.weight: Font.Bold }
                        Label {
                            text: "up " + Math.floor(Sys.uptimeH) + "h " + Math.round((Sys.uptimeH % 1) * 60) + "m"
                                  + (UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? "  ·  " + Math.round(UPower.displayDevice.percentage * 100) + "% battery" : "")
                            size: 12; color: Theme.textDim
                        }
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.mint; color2: Theme.ocean; glyph: "󰒓"; glyphSize: 17
                        onClicked: Ui.openSettings("general")
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.accent; glyph: "󰌾"; glyphSize: 16
                        onClicked: { Ui.control = false; Session.lock() }
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.coral; color2: "#B03A30"; glyph: "󰐥"; glyphSize: 16
                        onClicked: { Ui.control = false; Session.menu = true }
                    }
                }

                // quick toggles
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 10; columnSpacing: 10
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: Net.glyph; label: "Wi-Fi"
                        sublabel: Net.kind === "ethernet" ? "Ethernet" : Net.connected ? Net.ssid : Net.wifiEnabled ? "Not connected" : "Off"
                        checked: Net.wifiEnabled
                        onToggled: Net.setWifi(!Net.wifiEnabled)
                        expandable: true; expanded: Ui.wifiList
                        onExpand: { Ui.wifiList = !Ui.wifiList; if (Ui.wifiList) { Ui.btList = false; Net.scan() } }
                        onPressAndHold: expand()
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        readonly property var ad: Bluetooth.defaultAdapter
                        glyph: ad && ad.enabled ? "󰂯" : "󰂲"; label: "Bluetooth"
                        sublabel: !ad ? "No adapter" : ad.enabled ? (Bluetooth.devices.values.filter(d => d.connected).map(d => d.name)[0] || "On") : "Off"
                        checked: ad ? ad.enabled : false
                        onToggled: if (ad) ad.enabled = !ad.enabled
                        expandable: true; expanded: Ui.btList
                        onExpand: { Ui.btList = !Ui.btList; if (Ui.btList) { Ui.wifiList = false; BluetoothService.setEnabled(true) } }
                        onPressAndHold: expand()
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: Ui.dnd ? "󰂛" : "󰂚"; label: "Do not disturb"
                        sublabel: Ui.dnd ? "Bubbles held" : "Bubbles on"
                        checked: Ui.dnd; onColor: Theme.sky
                        onToggled: Ui.dnd = !Ui.dnd
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: Config.data.sounds ? "󰋋" : "󰟎"; label: "Sounds"
                        sublabel: Config.data.sounds ? "Glass & water" : "Silent"
                        checked: Config.data.sounds; onColor: Theme.mint
                        onToggled: Config.set("sounds", !Config.data.sounds)
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        readonly property var prof: PowerProfiles.profile
                        glyph: prof === PowerProfile.Performance ? "󰓅" : prof === PowerProfile.PowerSaver ? "󰌪" : "󰾅"
                        label: "Power"
                        sublabel: prof === PowerProfile.Performance ? "Performance" : prof === PowerProfile.PowerSaver ? "Power saver" : "Balanced"
                        checked: prof !== PowerProfile.Balanced; onColor: Theme.lime
                        onToggled: PowerProfiles.profile = prof === PowerProfile.Balanced ? PowerProfile.PowerSaver
                            : prof === PowerProfile.PowerSaver && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.Balanced
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: "󰖲"; label: "Gadgets"
                        sublabel: Ui.gadgets ? "On the desktop" : "Hidden"
                        checked: Ui.gadgets; onColor: Theme.aqua
                        onToggled: Ui.gadgets = !Ui.gadgets
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: "󰖔"; label: "Night light"
                        sublabel: NightLight.summary
                        checked: NightLight.enabled; onColor: Theme.coral
                        onToggled: NightLight.toggle()
                        onPressAndHold: { Ui.control = false; Ui.openSettings("display") }
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: "󰅶"; label: "Keep awake"
                        sublabel: Session.keepAwake ? "No sleep or lock" : "Off"
                        checked: Session.keepAwake; onColor: Theme.lime
                        onToggled: Session.keepAwake = !Session.keepAwake
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        glyph: Recorder.gCamera; label: "Screenshot"
                        sublabel: "An area, a screen or a window"
                        checked: false; onColor: Theme.sky
                        onToggled: { Ui.control = false; Recorder.pick("shot", 380) }
                    }
                    AquaToggle {
                        Layout.fillWidth: true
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

                // wifi picker (the › on the Wi-Fi tile)
                ColumnLayout {
                    id: wifiBox
                    Layout.fillWidth: true
                    visible: Ui.wifiList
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

                // bluetooth devices (long-press Bluetooth): scans while open
                ColumnLayout {
                    id: btBox
                    Layout.fillWidth: true
                    visible: Ui.btList
                    spacing: 4
                    readonly property bool scanning: Ui.btList && Ui.control && BluetoothService.enabled
                    onScanningChanged: BluetoothService.setScan(scanning)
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

                // sliders
                GlassPanel {
                    id: sliders
                    Layout.fillWidth: true
                    Layout.preferredHeight: sliderCol.implicitHeight + 28
                    Behavior on Layout.preferredHeight { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
                    radius: Theme.r(22); shadow: false; deep: true
                    clip: true
                    property bool mixer: false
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
                                visible: sliders.hasApps
                                glyph: "󰎆"; on: sliders.mixer
                                onClicked: sliders.mixer = !sliders.mixer
                            }
                            // the microphone
                            MiniKey {
                                visible: Audio.source !== null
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
                        AquaSlider {
                            Layout.fillWidth: true
                            glyph: "󰃠"
                            fill: Theme.sunGold
                            value: Brightness.value
                            onMoved: v => Brightness.set(v)
                        }
                    }
                }

                // now playing
                MediaCard { Layout.fillWidth: true; visible: Media.player !== null }


                // notifications
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Notifications"; size: 14; font.weight: Font.Bold; Layout.fillWidth: true }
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
                    model: Notifs.history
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
                Item { Layout.preferredHeight: 6 }
            }
        }
    }

    onVisibleChanged: if (Ui.control) Notifs.unread = 0
}
