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
        SettingRow { key: "performance"; label: "Performance"; description: "Eco uses fewer particles and a lower frame rate on battery; Max is everything at full tilt."
            Choice { options: [{ v: "eco", t: "Eco" }, { v: "balanced", t: "Balanced" }, { v: "max", t: "Max" }]; value: Config.data.performance; onPicked: v => Config.set("performance", v) } }
    }
}
