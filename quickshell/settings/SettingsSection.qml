import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components

// A titled glass group of settings rows.
ColumnLayout {
    id: sec
    property string title: ""
    property string description: ""
    default property alias rows: body.data
    Layout.fillWidth: true
    spacing: 6
    Label { visible: sec.title !== ""; text: sec.title; size: 15; font.weight: Font.Bold; display: true }
    Label { visible: sec.description !== ""; text: sec.description; size: 12; color: Theme.textDim; wrapMode: Text.WordWrap; Layout.fillWidth: true }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: body.implicitHeight + 20
        radius: Theme.r(20)
        color: Qt.rgba(1, 1, 1, 0.09)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.24)
        ColumnLayout {
            id: body
            x: 16; y: 10; width: parent.width - 32
            spacing: 4
        }
    }
}
