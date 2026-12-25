import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings
import "../../bar/BarWidgets.js" as BarWidgets

ColumnLayout {
    id: tab
    spacing: 18
    property string query: ""
    function setPinned(l) { Config.set("pinned", l) }
    readonly property var pins: Array.prototype.slice.call(Config.data.pinned || [])
    // ── bar widgets: three lists in settings (barLeft / barCenter / barRight)
    readonly property var sections: [{ key: "barLeft", t: "Left" }, { key: "barCenter", t: "Centre" }, { key: "barRight", t: "Right" }]
    function listOf(key) { return Array.prototype.slice.call(Config.data[key] || []) }
    readonly property var placed: listOf("barLeft").concat(listOf("barCenter"), listOf("barRight"))
    property string addTo: "barRight"
    function move(key, i, d) {
        const l = listOf(key), j = i + d
        if (j < 0 || j >= l.length) return
        l.splice(j, 0, l.splice(i, 1)[0]); Config.set(key, l)
    }
    function toSection(key, i, d) {
        const keys = sections.map(x => x.key), k = keys[keys.indexOf(key) + d]
        if (!k) return
        const from = listOf(key), to = listOf(k), id = from.splice(i, 1)[0]
        if (d > 0) to.unshift(id); else to.push(id)
        Config.set(key, from); Config.set(k, to)
    }
    function remove(key, i) { const l = listOf(key); l.splice(i, 1); Config.set(key, l) }
    function add(id) { const l = listOf(addTo); l.push(id); Config.set(addTo, l) }
    function resetWidgets() {
        Config.set("barLeft", ["workspaces", "window"]); Config.set("barCenter", ["clock"])
        Config.set("barRight", ["media", "tray", "recording", "network", "volume", "battery", "notifications", "control"])
    }

    SettingsSection {
        title: "Bar"
        SettingRow { key: "barShape"; label: "Type"
            description: Config.data.bar.shape === "framed" ? "The bar carries on round the screen as a thin glass frame; windows sit inside it."
                : Config.data.bar.shape === "full" ? "Attached to the screen's edge, end to end."
                : "A glass pill with the AQUA orb hanging off its end."
            Choice { options: [{ v: "floating", t: "Floating" }, { v: "full", t: "Attached" }, { v: "framed", t: "Framed" }]
                     value: Config.data.bar.shape; onPicked: v => Config.setIn("bar", "shape", v) } }
        SettingRow { key: "barCorners"; label: "Curved corners"; visible: Config.data.bar.shape !== "floating"
            description: "The glass curves where it meets the screen, instead of a square edge."
            AquaSwitch { checked: Config.data.bar.outerCorners; onToggled: Config.setIn("bar", "outerCorners", !checked) } }
        SettingRow { key: "barFrame"; label: "Frame width"; visible: Config.data.bar.shape === "framed"
            ValueSlider { width: 300; from: 4; to: 32; step: 1; value: Config.data.bar.frame; fill: Theme.sky
                          format: v => Math.round(v) + " px"; onMoved: v => Config.setIn("bar", "frame", Math.round(v)) } }
        SettingRow { key: "barRoundness"; label: "Roundness"; visible: Config.data.bar.shape === "floating"
            description: "Square ends (left) to fully rounded (right)."
            ValueSlider { width: 300; from: 0; to: 1; step: 0.05; value: Config.data.bar.roundness; fill: Theme.sky
                          onMoved: v => Config.setIn("bar", "roundness", v) } }
        SettingRow { key: "barPosition"; label: "Position"; description: "The panels it opens follow it."
            Choice { options: [{ v: "top", t: "Top" }, { v: "bottom", t: "Bottom" }]
                     value: Config.data.bar.position; onPicked: v => Config.setIn("bar", "position", v) } }
        SettingRow { key: "barSize"; label: "Height"
            Choice { options: [{ v: "compact", t: "Compact" }, { v: "normal", t: "Normal" }, { v: "tall", t: "Tall" }]
                     value: Config.data.bar.size; onPicked: v => Config.setIn("bar", "size", v) } }
        SettingRow { key: "barOrb"; label: "The AQUA orb"; description: "The big overhanging orb at the start. Off: add the small Launcher button where you like."
            AquaSwitch { checked: Config.data.bar.orb; onToggled: Config.setIn("bar", "orb", !checked) } }
        SettingRow { key: "barAutoHide"; label: "Hide the bar"; visible: Config.data.bar.shape !== "framed"
            description: "It slides away and comes back when the pointer touches the screen's edge, or when something it opens is open."
            AquaSwitch { checked: Config.data.bar.autoHide; onToggled: Config.setIn("bar", "autoHide", !checked) } }
    }

    SettingsSection {
        title: "Bar widgets"
        description: "What sits where. Arrows reorder; ◀ ▶ move a widget to the next section. Widgets with nothing to show (no battery, nothing playing) hide themselves."
        Repeater {
            model: tab.sections
            ColumnLayout {
                id: sec
                required property var modelData
                required property int index
                readonly property var items: tab.listOf(modelData.key)
                Layout.fillWidth: true
                spacing: 4
                Label { text: sec.modelData.t; size: 13; font.weight: Font.Bold; color: Theme.textDim; Layout.topMargin: sec.index ? 8 : 0 }
                Label { visible: sec.items.length === 0; text: "Empty"; size: 12; color: Theme.textDim; Layout.leftMargin: 6 }
                Repeater {
                    model: sec.items.length
                    Rectangle {
                        id: wr
                        required property int index
                        readonly property var info: BarWidgets.byId(sec.items[index]) || { t: sec.items[index], g: "󰘔", d: "Unknown widget" }
                        Layout.fillWidth: true
                        implicitHeight: 44; radius: Theme.r(14)
                        color: Qt.rgba(1, 1, 1, 0.1); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 6 }
                            spacing: 10
                            Glyph { text: wr.info.g; size: 18 }
                            ColumnLayout {
                                spacing: 0; Layout.fillWidth: true
                                Label { text: wr.info.t; size: 13; font.weight: Font.DemiBold }
                                Label { text: wr.info.d; size: 11; color: Theme.textDim; elide: Text.ElideRight; Layout.fillWidth: true }
                            }
                            MiniKey { glyph: "󰁍"; enabled: sec.index > 0; onClicked: tab.toSection(sec.modelData.key, wr.index, -1) }
                            MiniKey { glyph: "󰁝"; enabled: wr.index > 0; onClicked: tab.move(sec.modelData.key, wr.index, -1) }
                            MiniKey { glyph: "󰁅"; enabled: wr.index < sec.items.length - 1; onClicked: tab.move(sec.modelData.key, wr.index, 1) }
                            MiniKey { glyph: "󰁔"; enabled: sec.index < 2; onClicked: tab.toSection(sec.modelData.key, wr.index, 1) }
                            MiniKey { glyph: "󰅖"; danger: true; onClicked: tab.remove(sec.modelData.key, wr.index) }
                        }
                    }
                }
            }
        }
        SettingRow { key: "barWidgets"; label: "Add a widget"; description: "Pick a section, then a widget below."
            Row { spacing: 10
                Choice { options: tab.sections.map(x => ({ v: x.key, t: x.t })); value: tab.addTo; onPicked: v => tab.addTo = v }
                StudioButton { glyph: "󰑓"; text: "Reset"; onClicked: tab.resetWidgets() } } }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: BarWidgets.list.filter(x => tab.placed.indexOf(x.id) < 0)
                Rectangle {
                    id: chip
                    required property var modelData
                    width: chipRow.implicitWidth + 24; height: 32; radius: 16
                    color: chipMa.containsMouse ? Qt.rgba(1, 1, 1, 0.3) : Qt.rgba(1, 1, 1, 0.14)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, chipMa.containsMouse ? 0.8 : 0.35)
                    Row { id: chipRow; anchors.centerIn: parent; spacing: 6
                        Glyph { text: "󰐕"; size: 13; anchors.verticalCenter: parent.verticalCenter }
                        Glyph { text: chip.modelData.g; size: 15; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: chip.modelData.t; size: 12; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Sound.play("bubble", 0.5); tab.add(chip.modelData.id) } }
                            }
            }
        }
    }

    SettingsSection {
        title: "Control center"
        SettingRow { key: "controlItems"; label: "Arrange the control center"; description: "Move, resize, remove or add its tiles. The pencil at its top does the same."
            StudioButton { glyph: "󰏫"; text: "Edit…"; onClicked: Ui.editControl() } }
    }
    SettingsSection {
        title: "Dock"
        SettingRow { key: "dockEnabled"; label: "Show the dock"
            description: "Off: no dock at all. niri doesn't need one: the launcher opens apps, and the bar's Taskbar widget shows what's open."
            AquaSwitch { checked: Config.data.dockEnabled; onToggled: Config.set("dockEnabled", !checked) } }
        SettingRow { key: "dockAutoHide"; label: "Hide the dock"; visible: Config.data.dockEnabled
            description: "It sinks below the screen and comes back when the pointer touches the bottom edge."
            AquaSwitch { checked: Config.data.dockAutoHide; onToggled: Config.set("dockAutoHide", !checked) } }
    }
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
