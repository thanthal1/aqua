import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Niri
import qs.core
import qs.services
import qs.components
import qs.settings

// Window look, applied by niri through the rules the shell writes to
// ~/.config/niri/aqua-rules.kdl (services/WindowRules).
ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "All windows"
        SettingRow { key: "activeOpacity"; label: "Focused window opacity"
            ValueSlider { width: 300; from: 0.4; to: 1; value: Config.data.windows.activeOpacity; glyph: "󰖯"
                onMoved: v => Config.setIn("windows", "activeOpacity", v) } }
        SettingRow { key: "inactiveOpacity"; label: "Unfocused window opacity"
            ValueSlider { width: 300; from: 0.4; to: 1; value: Config.data.windows.inactiveOpacity; glyph: "󰖰"; fill: Theme.mint
                onMoved: v => Config.setIn("windows", "inactiveOpacity", v) } }
        SettingRow { key: "corners"; label: "Window corners"
            ValueSlider { width: 300; to: 30; step: 1; value: Config.data.windows.cornerRadius; glyph: "󰢡"; fill: Theme.lime
                format: v => Math.round(v) + " px"; onMoved: v => Config.setIn("windows", "cornerRadius", Math.round(v)) } }
        SettingRow { key: "blurInactive"; label: "Frost unfocused windows"; description: "Blur what's behind windows you aren't using."
            AquaSwitch { checked: Config.data.windows.blurInactive; onToggled: Config.setIn("windows", "blurInactive", !checked) } }
    }
    SettingsSection {
        id: per
        title: "Per app"
        description: "Every app with a window open, and every app you've set a rule for."
        readonly property var apps: {
            const ids = []
            for (const w of Niri.windows.values) if (w.appId && ids.indexOf(w.appId) < 0) ids.push(w.appId)
            for (const k of Object.keys(Config.data.appRules || {})) if (ids.indexOf(k) < 0) ids.push(k)
            return ids.sort()
        }
        SettingRow { key: "perApp"; label: per.apps.length ? per.apps.length + " apps" : "No apps open"; description: "Opacity, glass, floating and borders for one app." }
        Repeater {
            model: per.apps
            ColumnLayout {
                id: appRow
                required property string modelData
                readonly property var r: WindowRules.rule(modelData)
                readonly property var entry: AppIcons.entry(modelData)
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Image {
                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; sourceSize: Qt.size(56, 56)
                        source: Quickshell.iconPath(appRow.entry && appRow.entry.icon ? appRow.entry.icon : AppIcons.icon(appRow.modelData), "application-x-executable")
                    }
                    Label { text: appRow.entry ? appRow.entry.name : appRow.modelData; size: 13; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.preferredWidth: 150 }
                    ValueSlider {
                        Layout.fillWidth: true; from: 0.3; to: 1
                        value: appRow.r.opacity !== undefined ? appRow.r.opacity : Config.data.windows.activeOpacity
                        onMoved: v => WindowRules.apply(appRow.modelData, "opacity", v)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 38; Layout.bottomMargin: 6; spacing: 6
                    Pill { text: "Glass"; on: appRow.r.blur === true; onClicked: WindowRules.apply(appRow.modelData, "blur", on ? undefined : true) }
                    Pill { text: "Float"; on: appRow.r.floating === true; onClicked: WindowRules.apply(appRow.modelData, "floating", on ? undefined : true) }
                    Pill { text: "No border"; on: appRow.r.noBorder === true; onClicked: WindowRules.apply(appRow.modelData, "noBorder", on ? undefined : true) }
                    Pill { text: "Dim when idle"; on: appRow.r.inactiveOpacity !== undefined; onClicked: WindowRules.apply(appRow.modelData, "inactiveOpacity", on ? undefined : 0.7) }
                    Item { Layout.fillWidth: true }
                    Pill { text: "Reset"; visible: Object.keys(appRow.r).length > 0; onClicked: WindowRules.reset(appRow.modelData) }
                }
            }
        }
    }
}
