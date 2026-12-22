import QtQuick
import QtQuick.Layouts
import Quickshell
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
        title: "Night light"
        description: "Warmer, more orange screens in the evening, easier on the eyes. Hold the control centre's tile to get here."
        SettingRow { key: "nightLight"; label: "Night light"
            AquaSwitch { checked: Config.data.nightLight.enabled; onToggled: NightLight.toggle() } }
        SettingRow { key: "nightSchedule"; label: "When"
            description: Config.data.nightLight.schedule === "sun" ? (Weather.ready ? "Today: " + NightLight.warmAt + " to " + NightLight.coolAt + ", from the weather for " + (Weather.location || "your place") + "." : "Sunset and sunrise come from the weather; until it loads, 19:00 to 06:30.") : ""
            Choice { options: [{ v: "sun", t: "Sunset to sunrise" }, { v: "times", t: "Set times" }, { v: "always", t: "Always" }]
                     value: Config.data.nightLight.schedule; onPicked: v => Config.setIn("nightLight", "schedule", v) } }
        SettingRow { key: "nightTimes"; label: "From and to"; visible: Config.data.nightLight.schedule === "times"
            description: "24-hour, like 21:30. It fades in over half an hour."
            Row { spacing: 10
                AquaField { width: 110; prefix: "From"; text: Config.data.nightLight.from; mono: true
                    onEdited: t => { if (NightLight.valid(t)) Config.setIn("nightLight", "from", t) } }
                AquaField { width: 110; prefix: "To"; text: Config.data.nightLight.to; mono: true
                    onEdited: t => { if (NightLight.valid(t)) Config.setIn("nightLight", "to", t) } } } }
        SettingRow { key: "nightTemp"; label: "Warmth"; description: "Left is warmer."
            ValueSlider { width: 300; from: 2500; to: 6000; step: 100; value: Config.data.nightLight.temp; fill: Theme.coral
                format: v => Math.round(v) + " K"; onMoved: v => Config.setIn("nightLight", "temp", Math.round(v)) } }
    }
    SettingsSection {
        title: "Lock, sleep & power"
        SettingRow { key: "lockAfter"; label: "Lock after"; description: "Minutes without input before the screen locks. 0 = never."
            ValueSlider { width: 300; to: 60; step: 1; value: Config.data.lockAfterMinutes; fill: Theme.mint
                format: v => v < 1 ? "Never" : Math.round(v) + " min"; onMoved: v => Config.set("lockAfterMinutes", Math.round(v)) } }
        SettingRow { key: "lockTest"; label: "Test your password"
            description: "Opens the lock screen without locking. Type your password: it's checked exactly as the real lock checks it."
            StudioButton { glyph: "󰌾"; text: "Test"; onClicked: { Ui.settings = false; Quickshell.execDetached(["qs", "-c", "aqua", "ipc", "call", "lock", "preview"]) } } }
        SettingRow { key: "screenOff"; label: "Turn the screen off after"; description: "Minutes without input. Any key or touch turns it back on. Keep awake (control centre) pauses this, the lock and sleep."
            ValueSlider { width: 300; to: 60; step: 1; value: Config.data.screenOffMinutes; fill: Theme.sky
                format: v => v < 1 ? "Never" : Math.round(v) + " min"; onMoved: v => Config.set("screenOffMinutes", Math.round(v)) } }
        SettingRow { key: "suspendAfter"; label: "Sleep after"; description: "Minutes without input before the computer sleeps. It locks first."
            ValueSlider { width: 300; to: 120; step: 5; value: Config.data.suspendMinutes; fill: Theme.accent
                format: v => v < 1 ? "Never" : Math.round(v) + " min"; onMoved: v => Config.set("suspendMinutes", Math.round(v)) } }
        SettingRow { key: "batteryWarn"; label: "Warn when the battery is low"
            description: "A notification when it runs down to this, and an urgent one at 5%."
            ValueSlider { width: 300; to: 40; step: 1; value: Config.data.batteryWarn; fill: Theme.lime
                format: v => v < 1 ? "Only at 5%" : Math.round(v) + "%"; onMoved: v => Config.set("batteryWarn", Math.round(v)) } }
        SettingRow { key: "sessionCountdown"; label: "Countdown before restart and shut down"
            description: "The power menu counts down first, so a stray click can be cancelled. Off = straight away."
            ValueSlider { width: 300; to: 30; step: 1; value: Config.data.sessionCountdown; fill: Theme.coral
                format: v => v < 1 ? "Off" : Math.round(v) + " s"; onMoved: v => Config.set("sessionCountdown", Math.round(v)) } }
        SettingRow { key: "lockNow"; label: "Lock now"; description: "Mod+Escape does the same."
            StudioButton { glyph: "󰌾"; text: "Lock"; onClicked: { Ui.settings = false; Session.lock() } } }
    }
}
