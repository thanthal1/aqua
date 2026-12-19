import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "Time & weather"
        SettingRow { key: "clock24"; label: "24-hour clock"; description: "The bar, the lock screen and the clock gadgets."
            AquaSwitch { checked: Config.data.use24h; onToggled: Config.set("use24h", !checked) } }
        SettingRow { key: "units"; label: "Units"; description: "Temperatures and wind speeds."
            Choice { options: [{ v: "metric", t: "°C · km/h" }, { v: "imperial", t: "°F · mph" }]; value: Config.data.units; onPicked: v => Config.set("units", v) } }
        SettingRow { key: "location"; label: "Weather location"; description: "A city, or \"lat,lon\". Leave empty to guess from your connection."
            AquaField { width: 240; text: Config.data.weatherLocation; placeholder: "Automatic"
                onAccepted: Config.set("weatherLocation", text.trim())
                onFocusedChanged: if (!focused && text.trim() !== Config.data.weatherLocation) Config.set("weatherLocation", text.trim()) } }
    }
    SettingsSection {
        title: "Performance"
        SettingRow { key: "performance"; label: "Performance"; description: "Eco pauses the ambient motion (swimming, sheens, bubbles) and slows the wallpaper's light; opening, closing and hover animations stay. Max is everything at full tilt."
            Choice { options: [{ v: "eco", t: "Eco" }, { v: "balanced", t: "Balanced" }, { v: "max", t: "Max" }]; value: Config.data.performance; onPicked: v => Config.set("performance", v) } }
        SettingRow { key: "ecoOnPowerSaver"; label: "Eco in Power saver"; description: Theme.powerSaver && Config.data.ecoOnPowerSaver !== false ? "On now: the laptop is in Power saver, so AQUA is in Eco whatever the choice above." : "When the laptop is in Power saver, AQUA switches to Eco by itself."
            AquaSwitch { checked: Config.data.ecoOnPowerSaver !== false; onToggled: Config.set("ecoOnPowerSaver", !checked) } }
    }
}
