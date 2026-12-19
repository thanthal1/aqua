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
        title: "Aqua look"
        description: "Dress apps in Aqua, the way Dark Reader dresses websites: off until you switch it on, for every app or one at a time (Mod+Shift+A for the app you're in). Outside, a sky-to-leaf glass frame with a white rim and a coloured glow. Inside, bright Frutiger colours: GTK apps opened from the launcher or dock, Qt apps and terminals pick them up when they start (kitty straight away), and Firefox tints web pages after a restart. Apps that draw their own look (Electron, games) keep their colours."
        SettingRow { key: "aquaAll"; label: "Every app"; description: "Apps you switch off below stay as they are."
            AquaSwitch { checked: Config.data.windows.aquaAll; onToggled: Config.setIn("windows", "aquaAll", !checked) } }
        SettingRow { key: "aquaStyle"; label: "Palette"; description: "Apps can pick their own below."; stacked: true
            AquaStyles { value: Config.data.windows.aquaStyle; onPicked: v => Config.setIn("windows", "aquaStyle", v) } }
        SettingRow { key: "aquaStrength"; label: "Strength"; description: "Tint (up to 30%): accents and a light wash. Restyle (40–60%): the full Frutiger palette. Full Aqua (70% and up): everything, plus AQUA's rounded font. Apps can set their own below."
            ValueSlider { width: 360; from: 0; to: 1; step: 0.1; value: Config.data.windows.aquaStrength; glyph: "󰖌"; fill: Theme.lime
                format: v => Math.round(v * 100) + "% · " + WindowRules.stageName(v); labelWidth: 112
                onMoved: v => Config.setIn("windows", "aquaStrength", Math.round(v * 10) / 10) } }
        SettingRow { key: "aquaPageWallpaper"; label: "Wallpaper behind web pages"; description: "At 90% and up in Firefox, put your wallpaper behind pages. Off keeps pages on the light Aqua gradient. Apps with their own fix, like Discord, never get it."
            AquaSwitch { checked: Config.data.windows.aquaPageWallpaper; onToggled: Config.setIn("windows", "aquaPageWallpaper", !checked) } }
    }
    SettingsSection {
        id: per
        title: "Per app"
        description: "Every app with a window open, and every app you've set a rule for."
        readonly property var apps: {
            const ids = []
            for (const w of Niri.windows.values) if (w.appId && !WindowRules.isShell(w.appId) && ids.indexOf(w.appId) < 0) ids.push(w.appId)
            for (const k of Object.keys(Config.data.appRules || {})) if (ids.indexOf(k) < 0) ids.push(k)
            return ids.sort()
        }
        SettingRow { key: "perApp"; label: per.apps.length ? per.apps.length + " apps" : "No apps open"; description: "Aqua look, opacity, glass, floating and borders for one app." }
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
                        value: WindowRules.effectiveOpacity(appRow.modelData)
                        onMoved: v => WindowRules.apply(appRow.modelData, "opacity", v)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true; Layout.leftMargin: 38; Layout.bottomMargin: 6; spacing: 6
                    Pill { text: "Aqua"; on: WindowRules.aquaOn(appRow.modelData); onClicked: WindowRules.toggleAqua(appRow.modelData) }
                    Pill { text: "Glass"; on: appRow.r.blur === true; onClicked: WindowRules.apply(appRow.modelData, "blur", on ? undefined : true) }
                    Pill { text: "Float"; on: appRow.r.floating === true; onClicked: WindowRules.apply(appRow.modelData, "floating", on ? undefined : true) }
                    Pill { text: "No border"; on: appRow.r.noBorder === true; onClicked: WindowRules.apply(appRow.modelData, "noBorder", on ? undefined : true) }
                    Pill { text: "Dim when idle"; on: appRow.r.inactiveOpacity !== undefined; onClicked: WindowRules.apply(appRow.modelData, "inactiveOpacity", on ? undefined : 0.7) }
                    Item { Layout.fillWidth: true }
                    Pill { text: "Reset"; visible: Object.keys(appRow.r).length > 0; onClicked: WindowRules.reset(appRow.modelData) }
                }
                // this app's own palette and strength, while the look is on
                RowLayout {
                    visible: WindowRules.aquaOn(appRow.modelData)
                    Layout.fillWidth: true; Layout.leftMargin: 38; Layout.bottomMargin: 8; spacing: 8
                    AquaStyles {
                        compact: true
                        value: appRow.r.aquaStyle || Config.data.windows.aquaStyle
                        onPicked: v => WindowRules.apply(appRow.modelData, "aquaStyle", v === Config.data.windows.aquaStyle ? undefined : v)
                    }
                    ValueSlider {
                        Layout.fillWidth: true; from: 0; to: 1; step: 0.1; glyph: "󰖌"; fill: Theme.lime
                        value: WindowRules.strengthOf(appRow.modelData)
                        format: v => Math.round(v * 100) + "% · " + WindowRules.stageName(v); labelWidth: 112
                        onMoved: v => { const k = Math.round(v * 10) / 10
                            WindowRules.apply(appRow.modelData, "aquaStrength", k === Config.data.windows.aquaStrength ? undefined : k) }
                    }
                }
            }
        }
    }
}
