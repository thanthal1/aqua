import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        SettingRow { key: "about"; label: "AQUA"; description: "A Frutiger Aero desktop for niri, built on Quickshell. Glass, water, light and a lot of bubbles."
            GlossOrb { width: 56; height: 56; glyph: "󰖌"; glyphSize: 26; mouseArea.enabled: false } }
        SettingRow { label: "Files"; description: "Settings: ~/.config/aqua/settings.json · Gadgets: ~/.config/aqua/desktop-gadgets.json · Window rules: ~/.config/niri/aqua-rules.kdl"
            StudioButton { glyph: "󰉋"; text: "Open folder"; onClicked: Quickshell.execDetached(["xdg-open", Config.dir]) } }
        SettingRow { label: "Design log"; description: "Everything that was done to get here, and why."
            StudioButton { glyph: "󰈙"; text: "README"; onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellDir + "/../README.md"]) } }
    }
    SettingsSection {
        title: "Credits"
        SettingRow { label: "noctalia-shell"; description: "The Settings window's structure (sidebar, search that highlights a setting, sub-tabs) and the Bluetooth service and pairing helper are ported from noctalia-shell. MIT licence, Copyright (c) 2025 noctalia-dev." }
        SettingRow { label: "Quickshell"; description: "The toolkit the whole shell is built on (here, the noctalia-qs build)." }
        SettingRow { label: "niri"; description: "The scrollable-tiling compositor underneath." }
    }
}
