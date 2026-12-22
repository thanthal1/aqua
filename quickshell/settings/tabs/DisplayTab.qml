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
        title: "Brightness"
        SettingRow { key: "brightness"; label: "Brightness"; description: Brightness.available ? "" : "No backlight control found (brightnessctl)"
            ValueSlider { width: 300; enabled: Brightness.available; value: Brightness.value; glyph: "󰃠"; fill: Theme.sunGold; onMoved: v => Brightness.set(Math.max(0.02, v)) } }
    }
    // ── screens: one section each ────────────────────────────────────────
    Component.onCompleted: Outputs.refresh()
    Repeater {
        model: Screens.list
        SettingsSection {
            id: scr
            required property var modelData
            required property int index
            readonly property string n: modelData.name
            readonly property bool mine: !Outputs.own.includes(n)       // config.kdl doesn't set it
            readonly property var w: Outputs.want(n)
            readonly property bool isMain: modelData === Screens.main
            title: Screens.many ? Screens.label(modelData) : "Screen: " + Screens.label(modelData)
            description: Outputs.summary(n) + (mine ? "" : ". Your niri config.kdl sets this screen, so its resolution, scale and position stay there.")
            SettingRow { key: scr.index === 0 ? "mainScreen" : ""; label: "Main screen"; visible: Screens.many
                description: "The pets live here, and the lock and login screens show its wallpaper."
                AquaSwitch { checked: scr.isMain; onToggled: if (!scr.isMain) Config.set("mainScreen", scr.n) } }
            SettingRow { label: "Bar"; visible: Screens.many
                AquaSwitch { checked: Screens.pref(scr.n, "bar", true); onToggled: Screens.setPref(scr.n, "bar", !checked ? "" : false) } }
            SettingRow { label: "Dock"; visible: Screens.many && Config.data.dockEnabled
                AquaSwitch { checked: Screens.pref(scr.n, "dock", true); onToggled: Screens.setPref(scr.n, "dock", !checked ? "" : false) } }
            SettingRow { label: "Resolution"; visible: scr.mine && Outputs.resolutions(scr.n).length > 1
                Choice { options: Outputs.resolutions(scr.n).slice(0, 4); value: scr.w.mode || Outputs.currentMode(scr.n)
                         onPicked: v => Outputs.set(scr.n, "mode", v) } }
            SettingRow { label: "Scale"; visible: scr.mine
                description: "How big everything is. niri applies it straight away."
                ValueSlider { width: 300; from: 1; to: 3; step: 0.25; glyph: "󰍉"
                    value: scr.w.scale || (Outputs.outputs[scr.n] && Outputs.outputs[scr.n].logical ? Outputs.outputs[scr.n].logical.scale : 1)
                    format: v => v.toFixed(2) + "×"
                    onMoved: v => Outputs.set(scr.n, "scale", Math.round(v * 4) / 4) } }
            SettingRow { label: "Rotation"; visible: scr.mine
                Choice { options: [{ v: "normal", t: "None" }, { v: "90", t: "90°" }, { v: "180", t: "180°" }, { v: "270", t: "270°" }]
                         value: scr.w.transform || "normal"; onPicked: v => Outputs.set(scr.n, "transform", v === "normal" ? "" : v) } }
            SettingRow { label: "Where it is"; visible: scr.mine && Screens.many && !scr.isMain
                description: "Beside the main screen, so the pointer crosses where you expect."
                Choice { options: [{ v: "left", t: "Left" }, { v: "right", t: "Right" }, { v: "above", t: "Above" }, { v: "below", t: "Below" }]
                         value: scr.w.side || ""; onPicked: v => Outputs.set(scr.n, "side", v) } }
            SettingRow { label: "Turned on"; visible: scr.mine && Screens.many && !scr.isMain
                AquaSwitch { checked: !scr.w.off; onToggled: Outputs.set(scr.n, "off", checked ? true : "") } }
        }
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
