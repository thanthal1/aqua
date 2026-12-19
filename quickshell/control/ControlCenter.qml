import QtQuick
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
        x: panel.x; y: panel.y; width: panel.width; height: panel.height; radius: 32
    }

    property bool wifiList: false

    MouseArea { anchors.fill: parent; onClicked: Ui.control = false }

    GlassPanel {
        id: panel
        width: 420
        y: 64
        height: w.height - 64 - 96
        x: Ui.control ? w.width - width - 12 : w.width + 30
        Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        radius: 32
        tint: Qt.rgba(0.78, 0.94, 1.0, 0.22 - Theme.clarity * 0.1)
        tintBottom: Theme.alpha(Theme.ocean, 0.5)

        MouseArea { anchors.fill: parent }   // swallow clicks
        Keys.onEscapePressed: Ui.control = false

        Flickable {
            anchors.fill: parent
            anchors.margins: 18
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { width: 6 }

            ColumnLayout {
                id: col
                width: parent.width
                spacing: 14

                // header: user + battery + uptime
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    GlossOrb {
                        Layout.preferredWidth: 52; Layout.preferredHeight: 52
                        color: Theme.mint; color2: Theme.teal
                        glyph: "󰀄"; glyphSize: 26
                        sound: ""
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
                        onClicked: { Ui.control = false; Ui.launcher = true }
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
                        onPressAndHold: { w.wifiList = !w.wifiList; Net.scan() }
                    }
                    AquaToggle {
                        Layout.fillWidth: true
                        readonly property var ad: Bluetooth.defaultAdapter
                        glyph: ad && ad.enabled ? "󰂯" : "󰂲"; label: "Bluetooth"
                        sublabel: !ad ? "No adapter" : ad.enabled ? (Bluetooth.devices.values.filter(d => d.connected).map(d => d.name)[0] || "On") : "Off"
                        checked: ad ? ad.enabled : false
                        onToggled: if (ad) ad.enabled = !ad.enabled
                        onPressAndHold: { Ui.btList = !Ui.btList; if (Ui.btList) BluetoothService.setEnabled(true) }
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
                }

                // wifi list (long-press Wi-Fi)
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: w.wifiList
                    spacing: 4
                    Repeater {
                        model: Net.networks
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 38; radius: 19
                            color: modelData.active ? Theme.alpha(Theme.accent, 0.45) : Qt.rgba(1, 1, 1, 0.1)
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.35)
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                                Glyph { text: modelData.signal > 66 ? "󰤨" : modelData.signal > 33 ? "󰤥" : "󰤟"; size: 16 }
                                Label { text: modelData.ssid; size: 13; Layout.fillWidth: true }
                                Glyph { text: modelData.secure ? "󰌾" : ""; size: 12; color: Theme.textDim }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("toggle"); Net.connect(modelData.ssid) } }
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
                    Layout.fillWidth: true
                    Layout.preferredHeight: 104
                    radius: 22; shadow: false; deep: true
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 14
                        AquaSlider {
                            Layout.fillWidth: true
                            glyph: Audio.glyph
                            value: Math.min(1, Audio.volume)
                            onMoved: v => Audio.setVolume(v)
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

                // appearance
                Label { text: "Appearance"; size: 14; font.weight: Font.Bold }
                GlassPanel {
                    Layout.fillWidth: true
                    Layout.preferredHeight: appearance.implicitHeight + 28
                    radius: 22; shadow: false; deep: true
                    ColumnLayout {
                        id: appearance
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 12
                        // accent swatches
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Accent"; size: 12; Layout.preferredWidth: 90 }
                            Repeater {
                                model: ["#00BFEA", "#007ACD", "#79D9B0", "#B9ED73", "#147F91", "#A4B9F4", "#FF8A7A"]
                                GlossOrb {
                                    required property var modelData
                                    Layout.preferredWidth: 28; Layout.preferredHeight: 28
                                    color: modelData; color2: Qt.darker(modelData, 1.6)
                                    halo: false; sound: "toggle"
                                    active: Config.data.accent.toLowerCase() === modelData.toLowerCase()
                                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: "white"; visible: Config.data.accent.toLowerCase() === modelData.toLowerCase() }
                                    onClicked: Config.set("accent", modelData)
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Glass"; size: 12; Layout.preferredWidth: 90 }
                            AquaSlider { Layout.fillWidth: true; glyph: "󰂵"; value: Config.data.transparency; onMoved: v => Config.set("transparency", Math.round(v * 20) / 20) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Motion"; size: 12; Layout.preferredWidth: 90 }
                            AquaSlider { Layout.fillWidth: true; glyph: "󰑓"; fill: Theme.mint; value: Config.data.animationIntensity / 2; onMoved: v => Config.set("animationIntensity", Math.round(v * 20) / 10) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Performance"; size: 12; Layout.preferredWidth: 90 }
                            Repeater {
                                model: ["eco", "balanced", "max"]
                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: 30; radius: 15
                                    readonly property bool on: Config.data.performance === modelData
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: on ? Qt.lighter(Theme.accent, 1.3) : Qt.rgba(1, 1, 1, 0.18) }
                                        GradientStop { position: 1; color: on ? Theme.ocean : Qt.rgba(1, 1, 1, 0.06) }
                                    }
                                    border.width: 1; border.color: Qt.rgba(1, 1, 1, on ? 0.9 : 0.35)
                                    Label { anchors.centerIn: parent; text: modelData; size: 12; font.capitalization: Font.Capitalize }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Sound.play("toggle"); Config.set("performance", modelData) } }
                                }
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Time of day"; size: 12; Layout.preferredWidth: 90 }
                            Repeater {
                                model: [{ p: "", g: "󰔛" }, { p: "dawn", g: "󰖜" }, { p: "day", g: "󰖙" }, { p: "golden", g: "󰖛" }, { p: "dusk", g: "󰖚" }, { p: "night", g: "󰖔" }]
                                GlossOrb {
                                    required property var modelData
                                    Layout.preferredWidth: 30; Layout.preferredHeight: 30
                                    color: modelData.p === "night" ? Theme.deep : modelData.p === "dusk" ? "#C07AA0" : modelData.p === "golden" ? Theme.sunGold : modelData.p === "dawn" ? "#F4B8C8" : Theme.accent
                                    glyph: modelData.g; glyphSize: 14
                                    halo: false; sound: "swoosh"
                                    active: Daylight.phaseOverride === modelData.p
                                    onClicked: Daylight.phaseOverride = modelData.p
                                }
                            }
                        }
                        // pets
                        Label { text: "Desktop creatures"; size: 12 }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [["jellyfish", "🪼"], ["fish", "🐠"], ["frog", "🐸"], ["penguin", "🐧"], ["cat", "🐱"], ["butterfly", "🦋"], ["robot", "🤖"], ["climber", "🫧"]]
                                Rectangle {
                                    required property var modelData
                                    readonly property bool on: Config.data.pets[modelData[0]]
                                    width: 42; height: 42; radius: 21
                                    color: on ? Theme.alpha(Theme.accent, 0.55) : Qt.rgba(1, 1, 1, 0.08)
                                    border.width: 1; border.color: Qt.rgba(1, 1, 1, on ? 0.9 : 0.3)
                                    Text { anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 22; opacity: parent.on ? 1 : 0.45 }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { Sound.play("toggle"); Config.setIn("pets", modelData[0], !parent.on) } }
                                }
                            }
                        }
                    }
                }

                // windows: niri window rules, generated live (services/WindowRules)
                Label { text: "Windows"; size: 14; font.weight: Font.Bold }
                GlassPanel {
                    id: winPanel
                    Layout.fillWidth: true
                    Layout.preferredHeight: winCol.implicitHeight + 28
                    radius: 22; shadow: false; deep: true
                    // every app with an open window, plus any that already has a rule
                    readonly property var apps: {
                        const ids = []
                        for (const w of Niri.windows.values) if (w.appId && ids.indexOf(w.appId) < 0) ids.push(w.appId)
                        for (const k of Object.keys(Config.data.appRules || {})) if (ids.indexOf(k) < 0) ids.push(k)
                        return ids.sort()
                    }
                    ColumnLayout {
                        id: winCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                        spacing: 10
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Focused"; size: 12; Layout.preferredWidth: 90 }
                            AquaSlider { Layout.fillWidth: true; glyph: "󰖯"; value: (Config.data.windows.activeOpacity - 0.4) / 0.6
                                onMoved: v => Config.setIn("windows", "activeOpacity", Math.round((0.4 + v * 0.6) * 100) / 100) }
                            Label { text: Math.round(Config.data.windows.activeOpacity * 100) + "%"; size: 11; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Unfocused"; size: 12; Layout.preferredWidth: 90 }
                            AquaSlider { Layout.fillWidth: true; glyph: "󰖰"; fill: Theme.mint; value: (Config.data.windows.inactiveOpacity - 0.4) / 0.6
                                onMoved: v => Config.setIn("windows", "inactiveOpacity", Math.round((0.4 + v * 0.6) * 100) / 100) }
                            Label { text: Math.round(Config.data.windows.inactiveOpacity * 100) + "%"; size: 11; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Corners"; size: 12; Layout.preferredWidth: 90 }
                            AquaSlider { Layout.fillWidth: true; glyph: "󰢡"; fill: Theme.lime; value: Config.data.windows.cornerRadius / 30
                                onMoved: v => Config.setIn("windows", "cornerRadius", Math.round(v * 30)) }
                            Label { text: Config.data.windows.cornerRadius + "px"; size: 11; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Frost"; size: 12; Layout.preferredWidth: 90 }
                            Pill { text: "Blur unfocused windows"; on: Config.data.windows.blurInactive
                                onClicked: Config.setIn("windows", "blurInactive", !Config.data.windows.blurInactive) }
                            Item { Layout.fillWidth: true }
                        }
                        Label { text: "Per app"; size: 12; color: Theme.textDim; visible: winPanel.apps.length > 0 }
                        Repeater {
                            model: winPanel.apps
                            ColumnLayout {
                                id: appRow
                                required property string modelData
                                readonly property var r: WindowRules.rule(modelData)
                                readonly property var entry: AppIcons.entry(modelData)
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Image {
                                        Layout.preferredWidth: 24; Layout.preferredHeight: 24
                                        sourceSize: Qt.size(48, 48)
                                        source: Quickshell.iconPath(appRow.entry && appRow.entry.icon ? appRow.entry.icon : AppIcons.icon(appRow.modelData), "application-x-executable")
                                    }
                                    Label { text: appRow.entry ? appRow.entry.name : appRow.modelData; size: 12; elide: Text.ElideRight; Layout.preferredWidth: 96 }
                                    AquaSlider {
                                        Layout.fillWidth: true
                                        value: ((appRow.r.opacity !== undefined ? appRow.r.opacity : Config.data.windows.activeOpacity) - 0.3) / 0.7
                                        onMoved: v => WindowRules.apply(appRow.modelData, "opacity", Math.round((0.3 + v * 0.7) * 100) / 100)
                                    }
                                    Label { text: Math.round((appRow.r.opacity !== undefined ? appRow.r.opacity : Config.data.windows.activeOpacity) * 100) + "%"; size: 11; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
                                }
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 32
                                    spacing: 6
                                    Pill { text: "Glass"; on: appRow.r.blur === true
                                        onClicked: WindowRules.apply(appRow.modelData, "blur", appRow.r.blur === true ? undefined : true) }
                                    Pill { text: "Float"; on: appRow.r.floating === true
                                        onClicked: WindowRules.apply(appRow.modelData, "floating", appRow.r.floating === true ? undefined : true) }
                                    Pill { text: "No border"; on: appRow.r.noBorder === true
                                        onClicked: WindowRules.apply(appRow.modelData, "noBorder", appRow.r.noBorder === true ? undefined : true) }
                                    Pill { text: "Dim when idle"; on: appRow.r.inactiveOpacity !== undefined
                                        onClicked: WindowRules.apply(appRow.modelData, "inactiveOpacity", appRow.r.inactiveOpacity !== undefined ? undefined : 0.7) }
                                    Item { Layout.fillWidth: true }
                                    Pill { text: "Reset"; visible: Object.keys(appRow.r).length > 0; onClicked: WindowRules.reset(appRow.modelData) }
                                }
                            }
                        }
                    }
                }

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
                        radius: 18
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
                                Label { text: (modelData.app || "") + " · " + Qt.formatTime(modelData.time, "h:mm"); size: 10; color: Theme.textDim }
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
