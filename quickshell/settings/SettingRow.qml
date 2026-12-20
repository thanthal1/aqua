import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components

// One setting: label and description on the left, its control on the right.
// `key` lets search jump here: the row scrolls into view and glows (the
// same find-and-highlight noctalia's settings panel does).
Item {
    id: row
    property string key: ""
    property string label: ""
    property string description: ""
    property bool stacked: false          // put the control under the text (wide controls)
    default property alias control: slot.data
    readonly property bool isSettingRow: true
    Layout.fillWidth: true
    implicitHeight: lay.implicitHeight + 16

    function flash() { glow.opacity = 1; fade.restart() }
    Rectangle {
        id: glow
        anchors.fill: parent; anchors.margins: -4
        radius: Theme.r(14); opacity: 0
        color: Theme.alpha(Theme.aqua, 0.25); border.width: 2; border.color: Theme.aqua
        SequentialAnimation { id: fade; PauseAnimation { duration: 900 } NumberAnimation { target: glow; property: "opacity"; to: 0; duration: 900 } }
    }
    GridLayout {
        id: lay
        y: 8; width: parent.width
        columns: row.stacked ? 1 : 2
        columnSpacing: 16; rowSpacing: 8
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Label { text: row.label; size: 13; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            Label { visible: row.description !== ""; text: row.description; size: 11; color: Theme.textDim; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        }
        Item {
            id: slot
            Layout.alignment: row.stacked ? Qt.AlignLeft : Qt.AlignRight | Qt.AlignVCenter
            Layout.fillWidth: row.stacked
            implicitWidth: childrenRect.width; implicitHeight: childrenRect.height
        }
    }
}
