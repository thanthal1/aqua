import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings

// Window look, applied by niri through the rules the shell writes to
// ~/.config/niri/aqua-rules.kdl (services/WindowRules), and how windows are
// framed, laid out and moved: niri's own options (services/NiriOptions).
ColumnLayout {
    id: tab
    property int sub: 0
    spacing: 18
    SettingsSection {
        visible: tab.sub === 0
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
        visible: tab.sub === 0
        title: "Frames and title bars"
        NiriSwitch { id: fr; key: "frames"; label: "Frame around windows"; about: "A glass rim that lights up on the window you're using. Turn it off for one app under Per app." }
        NiriRow { id: fw; key: "frameWidth"; visible: fr.value === true; label: "Frame width"
            ValueSlider { width: 300; from: 1; to: 12; step: 1; glyph: "󰢡"; value: fw.value || 3; format: v => Math.round(v) + " px"; onMoved: v => fw.set(Math.round(v)) } }
        NiriRow { id: fc; key: "frameColour"; visible: fr.value === true; label: "Frame colour"
            Choice { options: [{ v: "aqua", t: "As it comes" }, { v: "accent", t: "Accent colour" }]; value: fc.value; onPicked: v => fc.set(v) } }
        NiriSwitch { key: "shadows"; label: "Shadows" }
        NiriSwitch { key: "titleBars"; label: "Apps' own title bars"; about: "Lets apps draw a title bar with close and minimise buttons. Off, most leave it out (some, like GNOME's apps, always draw theirs). For apps you open from now on." }
    }
    SettingsSection {
        visible: tab.sub === 0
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
    NiriReset { visible: tab.sub === 0; options: ["frames", "frameWidth", "frameColour", "shadows", "titleBars"] }

    // ── layout and motion ───────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 1
        title: "Arranging windows"
        NiriRow { id: gp; key: "gaps"; label: "Space between windows"
            ValueSlider { width: 300; from: 0; to: 48; step: 1; glyph: "󰕴"; value: gp.value === undefined ? 14 : gp.value; format: v => Math.round(v) + " px"; onMoved: v => gp.set(Math.round(v)) } }
        NiriRow { id: nw; key: "newWidth"; label: "New windows take up"; about: "Of the screen's width. Mod+R steps an open one through these sizes."
            Choice { options: [{ v: 0.333, t: "A third" }, { v: 0.5, t: "Half" }, { v: 0.667, t: "Two thirds" }, { v: 1, t: "All of it" }]; value: nw.value; onPicked: v => nw.set(v) } }
        NiriRow { id: ce; key: "centre"; label: "Centre the window you're using"
            Choice { options: [{ v: "never", t: "No" }, { v: "on-overflow", t: "When it doesn't fit" }, { v: "always", t: "Always" }]; value: ce.value; onPicked: v => ce.set(v) } }
        NiriSwitch { key: "centreSingle"; label: "Centre a window on its own"; about: "Instead of at the left edge." }
        NiriSwitch { key: "tabs"; label: "Stack windows as tabs"; about: "Windows you put in one column share it as tabs, instead of splitting its height." }
    }
    SettingsSection {
        visible: tab.sub === 1
        title: "Workspaces and overview"
        NiriSwitch { key: "backAndForth"; label: "Same shortcut goes back"; about: "Pressing the shortcut of the workspace you're on returns you to the last one." }
        NiriSwitch { key: "emptyAbove"; label: "Empty workspace at the top"; about: "There's always one at the bottom. This keeps one above the first as well." }
        NiriRow { id: hc; key: "hotCorners"; label: "Corners that open the overview"; about: "Push the pointer into one to see all your windows. None picked: off."
            Grid {
                columns: 2; spacing: 6
                Repeater {
                    model: [{ v: "top-left", t: "Top left" }, { v: "top-right", t: "Top right" }, { v: "bottom-left", t: "Bottom left" }, { v: "bottom-right", t: "Bottom right" }]
                    Pill {
                        required property var modelData
                        width: 100
                        text: modelData.t
                        on: (hc.value || []).includes(modelData.v)
                        onClicked: hc.set(on ? hc.value.filter(c => c !== modelData.v) : (hc.value || []).concat([modelData.v]))
                    }
                }
            } }
        NiriRow { id: oz; key: "overviewZoom"; label: "Size of windows in the overview"
            ValueSlider { width: 300; from: 0.2; to: 0.75; step: 0.01; glyph: "󰍉"; value: oz.value || 0.5; onMoved: v => oz.set(v) } }
    }
    SettingsSection {
        visible: tab.sub === 1
        title: "Movement"
        NiriSwitch { id: wm; key: "windowMotion"; label: "Animate windows"; about: "Opening, closing, moving and switching workspaces. The bar and gadgets have their own setting, in Appearance." }
        NiriRow { id: wv; key: "windowSpeed"; visible: wm.value === true; label: "Speed"
            ValueSlider { width: 300; from: 0.5; to: 3; step: 0.1; glyph: "󰓅"; fill: Theme.mint; value: wv.value || 1; format: v => v.toFixed(1) + "×"; onMoved: v => wv.set(Math.round(v * 10) / 10) } }
    }
    NiriReset { visible: tab.sub === 1
        options: ["gaps", "newWidth", "centre", "centreSingle", "tabs", "backAndForth", "emptyAbove", "hotCorners", "overviewZoom", "windowMotion", "windowSpeed"] }

    SettingsSection {
        id: per
        visible: tab.sub === 2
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
