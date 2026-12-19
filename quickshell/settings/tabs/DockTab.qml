import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    id: tab
    spacing: 18
    property string query: ""
    function setPinned(l) { Config.set("pinned", l) }
    readonly property var pins: Array.prototype.slice.call(Config.data.pinned || [])
    SettingsSection {
        title: "Pinned apps"
        description: "In order, left to right. Drag-free: use the arrows."
        SettingRow { key: "pinned"; visible: false }
        Repeater {
            model: tab.pins.length
            RowLayout {
                id: pr
                required property int index
                readonly property string id_: tab.pins[index]
                readonly property var e: Apps.byId(id_)
                Layout.fillWidth: true; spacing: 10
                Image { Layout.preferredWidth: 28; Layout.preferredHeight: 28; sourceSize: Qt.size(56, 56)
                    source: Quickshell.iconPath(pr.e ? pr.e.icon : AppIcons.icon(pr.id_), "application-x-executable") }
                Label { text: pr.e ? pr.e.name : pr.id_ + " (not installed)"; size: 13; Layout.fillWidth: true; color: pr.e ? Theme.text : Theme.textDim }
                MiniKey { glyph: "󰁝"; enabled: pr.index > 0; onClicked: { const l = tab.pins.slice(); l.splice(pr.index - 1, 0, l.splice(pr.index, 1)[0]); tab.setPinned(l) } }
                MiniKey { glyph: "󰁅"; enabled: pr.index < tab.pins.length - 1; onClicked: { const l = tab.pins.slice(); l.splice(pr.index + 1, 0, l.splice(pr.index, 1)[0]); tab.setPinned(l) } }
                MiniKey { glyph: "󰅖"; danger: true; onClicked: { const l = tab.pins.slice(); l.splice(pr.index, 1); tab.setPinned(l) } }
            }
        }
    }
    SettingsSection {
        title: "Add an app"
        AquaField { Layout.fillWidth: true; prefix: "󰍉"; placeholder: "Search apps"; onEdited: t => tab.query = t }
        Repeater {
            model: tab.query.trim() ? Apps.search(tab.query).filter(e => tab.pins.indexOf(e.id) < 0).slice(0, 6) : []
            RowLayout {
                required property var modelData
                Layout.fillWidth: true; spacing: 10
                Image { Layout.preferredWidth: 28; Layout.preferredHeight: 28; sourceSize: Qt.size(56, 56); source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                Label { text: modelData.name; size: 13; Layout.fillWidth: true }
                StudioButton { glyph: "󰐃"; text: "Pin"; onClicked: tab.setPinned(tab.pins.concat([modelData.id])) }
            }
        }
    }
}
