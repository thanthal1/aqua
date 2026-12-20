import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services

// One Bluetooth device: icon, name, status, the main action, and forget.
// Click the row to connect / disconnect / pair (BluetoothService.activate).
Rectangle {
    id: row
    required property var device
    property bool compact: false          // control center: no forget/auto-connect extras
    readonly property bool busy: BluetoothService.busy(device)
    implicitHeight: compact ? 40 : 52
    radius: Theme.r(height / 2)
    color: device.connected ? Theme.alpha(Theme.accent, 0.45) : Qt.rgba(1, 1, 1, ma.containsMouse ? 0.18 : 0.1)
    border.width: 1; border.color: Qt.rgba(1, 1, 1, device.connected ? 0.7 : 0.3)
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    MouseArea {
        id: ma
        anchors.fill: parent; hoverEnabled: true
        cursorShape: row.busy ? Qt.BusyCursor : Qt.PointingHandCursor
        onClicked: if (!row.busy) { Sound.play("toggle"); BluetoothService.activate(row.device) }
    }
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 8
        spacing: 10
        Glyph {
            text: BluetoothService.glyph(row.device); size: row.compact ? 16 : 20
            SequentialAnimation on opacity { running: row.busy && Theme.animate; loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
        }
        ColumnLayout {
            spacing: 0; Layout.fillWidth: true
            Label { text: row.device.name || row.device.address; size: 13; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
            Label { visible: !row.compact; text: BluetoothService.status(row.device); size: 11; color: Theme.textDim }
        }
        Label { visible: row.compact; text: BluetoothService.status(row.device); size: 11; color: Theme.textDim }
        Pill {
            visible: !row.compact && row.device.paired
            text: "Auto-connect"
            on: BluetoothService.autoConnect(row.device)
            onClicked: BluetoothService.setAutoConnect(row.device, !on)
        }
        StudioButton {
            visible: !row.compact && !row.busy
            text: row.device.connected ? "Disconnect" : row.device.paired ? "Connect" : "Pair"
            primary: !row.device.connected
            onClicked: BluetoothService.activate(row.device)
        }
        MiniKey {
            visible: row.device.paired && !row.busy
            glyph: "󰆴"; danger: true
            onClicked: BluetoothService.forget(row.device)
        }
    }
}
