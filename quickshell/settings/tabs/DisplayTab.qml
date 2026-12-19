import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "Screen"
        SettingRow { key: "brightness"; label: "Brightness"; description: Brightness.available ? "" : "No backlight control found (brightnessctl)"
            ValueSlider { width: 300; enabled: Brightness.available; value: Brightness.value; glyph: "󰃠"; fill: Theme.sunGold; onMoved: v => Brightness.set(Math.max(0.02, v)) } }
    }
    SettingsSection {
        title: "Lock"
        SettingRow { key: "lockAfter"; label: "Lock after"; description: "Minutes without input before the screen locks. 0 = never."
            ValueSlider { width: 300; to: 60; step: 1; value: Config.data.lockAfterMinutes; fill: Theme.mint
                format: v => v < 1 ? "Never" : Math.round(v) + " min"; onMoved: v => Config.set("lockAfterMinutes", Math.round(v)) } }
        SettingRow { key: "lockNow"; label: "Lock now"; description: "Mod+Escape does the same."
            StudioButton { glyph: "󰌾"; text: "Lock"; onClicked: { Ui.settings = false; Session.lock() } } }
    }
}
