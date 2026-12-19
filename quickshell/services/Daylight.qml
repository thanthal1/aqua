pragma Singleton
import QtQuick
import Quickshell
import qs.core

// The desktop's sense of time: how bright the world is, where the sun sits,
// and which wallpaper world we're in when settings.wallpaper is "auto".
Singleton {
    id: d

    property date now: clock.date
    readonly property int minute: now.getHours() * 60 + now.getMinutes()
    readonly property int rise: Weather.sunriseMin
    readonly property int set: Weather.sunsetMin

    // 0 at night, ramps through dawn, 1 at solar noon
    readonly property real daylight: {
        const span = set - rise
        if (minute < rise - 40 || minute > set + 40) return 0.02
        const k = (minute - rise) / span
        const arc = Math.sin(Math.max(0, Math.min(1, k)) * Math.PI)
        const twilight = minute < rise ? 1 - (rise - minute) / 40 : minute > set ? 1 - (minute - set) / 40 : 1
        return Math.max(0.02, Math.min(1, 0.12 + arc * 0.88) * twilight)
    }
    // sun x position across the sky (0..1)
    readonly property real sunX: Math.max(0.08, Math.min(0.92, (minute - rise) / Math.max(1, set - rise)))
    readonly property bool isNight: daylight < 0.1

    // which graded variant of the wallpaper to show
    // (dawn / day / golden / dusk / night — made by wallpapers/process.sh)
    readonly property string phase: {
        if (minute < rise - 45 || minute > set + 50) return "night"
        if (minute < rise + 75) return "dawn"
        if (minute > set - 25) return "dusk"
        if (minute > set - 150) return "golden"
        return "day"
    }
    property string phaseOverride: ""          // for previews / Super+Shift+W
    readonly property string shownPhase: phaseOverride || phase
    readonly property var phases: ["dawn", "day", "golden", "dusk", "night"]
    function cyclePhase() { phaseOverride = phases[(phases.indexOf(shownPhase) + 1) % 5] }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
