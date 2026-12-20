import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

// Wi-Fi and Bluetooth. The Bluetooth half follows noctalia-shell's
// Connections → Bluetooth tab (MIT, Copyright (c) 2025 noctalia-dev):
// connected / paired / nearby lists, scanning while open, discoverability,
// per-device auto-connect, and a prompt for PINs and passkeys.
ColumnLayout {
    id: tab
    property int sub: 0
    spacing: 18

    // ── Wi-Fi ───────────────────────────────────────────────────────────
    property string joining: ""        // secured network waiting for a password
    Timer { running: tab.sub === 0 && tab.visible; interval: 10000; repeat: true; triggeredOnStart: true; onTriggered: Net.scan() }
    SettingsSection {
        visible: tab.sub === 0
        title: "Wi-Fi"
        SettingRow { key: "wifi"; label: "Wi-Fi"
            description: Net.kind === "ethernet" ? "Using wired ethernet" : Net.connected ? "Connected to " + Net.ssid : Net.wifiEnabled ? "Not connected" : "Off"
            AquaSwitch { checked: Net.wifiEnabled; onToggled: Net.setWifi(!checked) } }
    }
    SettingsSection {
        visible: tab.sub === 0 && Net.wifiEnabled
        title: "Networks"
        SettingRow { key: "networks"; label: Net.connecting ? "Connecting to " + Net.connecting + "…" : Net.scanning && !Net.networks.length ? "Scanning…" : Net.networks.length + " nearby"
            description: Net.error ? "󰀦 " + Net.error : ""
            StudioButton { glyph: "󰑐"; text: "Scan"; onClicked: Net.scan() } }
        Repeater {
            model: Net.networks
            ColumnLayout {
                id: nw
                required property var modelData
                readonly property bool saved: Net.known.indexOf(modelData.ssid) >= 0
                Layout.fillWidth: true; spacing: 6
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 48; radius: Theme.r(24)
                    color: nw.modelData.active ? Theme.alpha(Theme.accent, 0.45) : Qt.rgba(1, 1, 1, nma.containsMouse ? 0.18 : 0.1)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
                    MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 8; spacing: 10
                        Glyph { text: nw.modelData.signal > 66 ? "󰤨" : nw.modelData.signal > 33 ? "󰤥" : "󰤟"; size: 18 }
                        ColumnLayout {
                            spacing: 0; Layout.fillWidth: true
                            Label { text: nw.modelData.ssid; size: 13; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                            Label { text: (nw.modelData.active ? "Connected" : nw.saved ? "Saved" : nw.modelData.secure ? "Secured" : "Open") + " · " + nw.modelData.signal + "%"; size: 11; color: Theme.textDim }
                        }
                        StudioButton {
                            visible: Net.connecting !== nw.modelData.ssid
                            text: nw.modelData.active ? "Disconnect" : "Connect"; primary: !nw.modelData.active
                            onClicked: {
                                if (nw.modelData.active) Net.disconnect()
                                else if (nw.modelData.secure && !nw.saved) { tab.joining = nw.modelData.ssid; pw.text = ""; pw.focusInput() }
                                else Net.connect(nw.modelData.ssid)
                            }
                        }
                        MiniKey { visible: nw.saved; glyph: "󰆴"; danger: true; onClicked: Net.forget(nw.modelData.ssid) }
                    }
                }
                RowLayout {
                    visible: tab.joining === nw.modelData.ssid
                    Layout.leftMargin: 44; spacing: 8
                    AquaField { id: pw; Layout.preferredWidth: 260; placeholder: "Password"
                        onAccepted: { Net.connect(tab.joining, text); tab.joining = "" }
                        echoMode: TextInput.Password }
                    StudioButton { text: "Join"; primary: true; onClicked: { Net.connect(tab.joining, pw.text); tab.joining = "" } }
                    StudioButton { text: "Cancel"; onClicked: tab.joining = "" }
                }
            }
        }
    }

    // ── Bluetooth ───────────────────────────────────────────────────────
    readonly property bool scanHere: sub === 1 && visible && Ui.settings && BluetoothService.enabled
    onScanHereChanged: BluetoothService.setScan(scanHere)
    Component.onDestruction: BluetoothService.setScan(false)
    SettingsSection {
        visible: tab.sub === 1
        title: "Bluetooth"
        SettingRow { key: "bluetooth"; label: "Bluetooth"
            description: !BluetoothService.available ? "No Bluetooth adapter found (is bluetooth.service running?)"
                : BluetoothService.blocked ? "Blocked by a hardware switch or airplane mode" : BluetoothService.enabled ? "On" : "Off"
            AquaSwitch { enabled: BluetoothService.available; checked: BluetoothService.enabled; onToggled: BluetoothService.setEnabled(!checked) } }
        SettingRow { key: "discoverable"; visible: BluetoothService.enabled; label: "Visible to other devices"; description: "Let phones and computers find this one to pair."
            AquaSwitch { checked: BluetoothService.discoverable; onToggled: BluetoothService.setDiscoverable(!checked) } }
    }
    BluetoothPrompt { visible: tab.sub === 1 && BluetoothService.prompt !== ""; Layout.fillWidth: true }
    SettingsSection {
        visible: tab.sub === 1 && BluetoothService.enabled && BluetoothService.connected.length > 0
        title: "Connected"
        SettingRow { key: "devices"; visible: false }
        Repeater { model: BluetoothService.connected; BluetoothDeviceRow { required property var modelData; device: modelData; Layout.fillWidth: true } }
    }
    SettingsSection {
        visible: tab.sub === 1 && BluetoothService.enabled && BluetoothService.paired.length > 0
        title: "Paired"
        Repeater { model: BluetoothService.paired; BluetoothDeviceRow { required property var modelData; device: modelData; Layout.fillWidth: true } }
    }
    SettingsSection {
        visible: tab.sub === 1 && BluetoothService.enabled
        title: "Nearby"
        description: BluetoothService.scanning ? "Searching… put your device in pairing mode." : ""
        SettingRow { key: "devices"; visible: BluetoothService.nearby.length === 0; label: "Nothing found yet" }
        Repeater { model: BluetoothService.nearby; BluetoothDeviceRow { required property var modelData; device: modelData; Layout.fillWidth: true } }
    }
    SettingsSection {
        visible: tab.sub === 1
        title: "Options"
        SettingRow { key: "btAutoConnect"; label: "Reconnect devices automatically"; description: "When Bluetooth turns on, reconnect devices that have Auto-connect on."
            AquaSwitch { checked: Config.data.bluetooth.autoConnect; onToggled: Config.setIn("bluetooth", "autoConnect", !checked) } }
        SettingRow { key: "btHideUnnamed"; label: "Hide unnamed devices"; description: "Nearby devices that only show an address."
            AquaSwitch { checked: Config.data.bluetooth.hideUnnamed; onToggled: Config.setIn("bluetooth", "hideUnnamed", !checked) } }
    }
}
