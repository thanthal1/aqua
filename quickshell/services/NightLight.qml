pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Night light: warmer screens in the evening, through wlsunset.
//   settings.nightLight.enabled   on or off (the control centre tile)
//   .schedule  "sun"    sunset to sunrise, from the weather's times for your place
//              "times"  from .from to .to (HH:MM, 24-hour)
//              "always" warm all the time
//   .temp      how warm at night, in kelvin (lower = more orange)
// wlsunset fades between day and night itself.
Singleton {
    id: n
    readonly property var cfg: Config.data.nightLight
    readonly property bool enabled: cfg.enabled
    readonly property string schedule: cfg.schedule
    readonly property int temp: Math.max(1500, Math.min(6000, cfg.temp))

    function hhmm(min) { min = ((Math.round(min) % 1440) + 1440) % 1440; return String(Math.floor(min / 60)).padStart(2, "0") + ":" + String(min % 60).padStart(2, "0") }
    function valid(t) { return /^([01]?[0-9]|2[0-3]):[0-5][0-9]$/.test(t || "") }
    // when it warms up and cools down again
    readonly property string warmAt: schedule === "times" && valid(cfg.from) ? cfg.from : hhmm(Weather.sunsetMin)
    readonly property string coolAt: schedule === "times" && valid(cfg.to) ? cfg.to : hhmm(Weather.sunriseMin)
    readonly property string summary: !enabled ? "Off"
        : schedule === "always" ? "On, " + temp + " K"
        : (schedule === "sun" ? "Sunset to sunrise" : warmAt + " to " + coolAt)

    readonly property var command: schedule === "always"
        // its trick for "always": a day one minute long, at midnight
        ? ["wlsunset", "-t", String(temp), "-T", "6500", "-S", "23:59", "-s", "00:00", "-d", "1"]
        : ["wlsunset", "-t", String(temp), "-T", "6500", "-S", coolAt, "-s", warmAt, "-d", "1800"]

    Process {
        id: run
        command: n.command
        running: n.enabled && !n.restarting
        stderr: SplitParser { onRead: l => { if (/error|fail|unable|not supported|no output/i.test(l)) console.warn("night light: " + l) } }
    }
    // a changed schedule or warmth restarts it
    property bool restarting: false
    onCommandChanged: if (run.running) { restarting = true; restart.restart() }
    Timer { id: restart; interval: 300; onTriggered: n.restarting = false }

    function toggle() { Config.setIn("nightLight", "enabled", !enabled) }
}
