import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services

// What a device needs from you while pairing: confirm a code, type a PIN,
// or type a code on the device itself. Shown wherever devices are listed.
Rectangle {
    id: p
    readonly property var d: BluetoothService.pairingDevice
    visible: d !== null && BluetoothService.prompt !== ""
    implicitHeight: visible ? col.implicitHeight + 24 : 0
    radius: Theme.r(18)
    color: Theme.alpha(Theme.sunGold, 0.18)
    border.width: 1.5; border.color: Theme.sunGold
    ColumnLayout {
        id: col
        x: 14; y: 12; width: parent.width - 28
        spacing: 8
        Label {
            text: "󰂯  Pairing with " + (p.d ? (p.d.name || p.d.address) : "")
            size: 14; font.weight: Font.Bold; color: Theme.sunGold
        }
        Label {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; size: 12
            text: BluetoothService.prompt === "confirm" ? "Does the device show this code? Only confirm if it matches."
                : BluetoothService.prompt === "pin" ? "Type the PIN or passkey for this device (often 0000 or 1234, or shown on the device)."
                : "Type this code on the device, then press Enter on it."
        }
        Text {
            visible: BluetoothService.prompt !== "pin"
            text: BluetoothService.passkey.replace(/(\d{3})(\d{3})/, "$1 $2")
            color: Theme.text; font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 30; font.letterSpacing: 4
        }
        AquaField {
            id: pin
            visible: BluetoothService.prompt === "pin"
            Layout.preferredWidth: 220
            placeholder: "PIN"
            onAccepted: BluetoothService.submitPin(text)
        }
        RowLayout {
            spacing: 8
            StudioButton { visible: BluetoothService.prompt === "confirm"; glyph: "󰄬"; text: "It matches"; primary: true; onClicked: BluetoothService.confirm(true) }
            StudioButton { visible: BluetoothService.prompt === "confirm"; glyph: "󰅖"; text: "It doesn't"; onClicked: BluetoothService.confirm(false) }
            StudioButton { visible: BluetoothService.prompt === "pin"; glyph: "󰄬"; text: "Pair"; primary: true; onClicked: BluetoothService.submitPin(pin.text) }
            StudioButton { visible: BluetoothService.prompt !== "confirm"; text: "Cancel"; onClicked: BluetoothService.cancelPair() }
        }
    }
}
