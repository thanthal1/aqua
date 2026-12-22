pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.core

// Low-battery warnings: a notification once the battery falls to
// settings.batteryWarn percent while it's running down, and an urgent one
// at 5%. Each warns once per discharge; plugging in resets them.
Singleton {
    id: b
    readonly property var dev: UPower.displayDevice
    readonly property bool laptop: dev !== null && dev.isLaptopBattery
    readonly property int percent: dev ? Math.round(dev.percentage * 100) : 100
    readonly property bool draining: dev !== null && dev.state === UPowerDeviceState.Discharging
    readonly property int warnAt: Config.data.batteryWarn
    readonly property int criticalAt: 5
    property int warned: 101        // the lowest level already warned at, this discharge

    onPercentChanged: check()
    onDrainingChanged: check()
    onWarnAtChanged: warned = 101
    Component.onCompleted: check()

    function left() {
        const s = dev ? dev.timeToEmpty : 0
        if (!s || s <= 0) return ""
        const m = Math.round(s / 60)
        return m >= 60 ? "About " + Math.floor(m / 60) + " h " + (m % 60) + " min left." : "About " + m + " minutes left."
    }
    function check() {
        if (!laptop) return
        if (!draining) { warned = 101; return }
        if (percent <= criticalAt && warned > criticalAt) {
            warned = criticalAt
            Quickshell.execDetached(["notify-send", "-a", "AQUA", "-u", "critical", "-i", "battery-caution",
                                     "Battery almost empty: " + percent + "%",
                                     (left() + " Plug in now, or save your work.").trim()])
            Sound.play("error")
        } else if (warnAt > 0 && percent <= warnAt && warned > warnAt) {
            warned = warnAt
            Quickshell.execDetached(["notify-send", "-a", "AQUA", "-i", "battery-low",
                                     "Battery low: " + percent + "%",
                                     (left() + " Plug in soon, or switch to Power saver.").trim()])
        }
    }
}
