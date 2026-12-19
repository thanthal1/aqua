pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// AQUA design tokens. Every colour, radius, font and timing in the shell
// comes from here so the whole desktop can be re-tinted from settings.json.
Singleton {
    id: t

    // ---- the core palette (Project AQUA spec) ----
    readonly property color aqua:  "#00BFEA"
    readonly property color ocean: "#007ACD"
    readonly property color mint:  "#79D9B0"
    readonly property color lime:  "#B9ED73"
    readonly property color ice:   "#E6FAFF"
    readonly property color glass: "#FFFFFF"
    readonly property color teal:  "#147F91"
    readonly property color sky:   "#A4B9F4"

    // deeper supporting tones
    readonly property color abyss:   "#04263F"
    readonly property color deep:    "#0A3D62"
    readonly property color sunGold: "#FFE38A"
    readonly property color coral:   "#FF8A7A"

    // accent is configurable (settings.json "accent")
    readonly property color accent: Config.accent
    readonly property color accent2: Config.accentSecondary

    // ---- glass ----
    // transparency 0..1 from settings; 1 = most see-through
    readonly property real clarity: Config.transparency
    readonly property color glassFill:      Qt.rgba(0.86, 0.96, 1.0, 0.30 - clarity * 0.16)
    readonly property color glassFillDeep:  Qt.rgba(0.02, 0.20, 0.33, 0.55 - clarity * 0.20)
    readonly property color glassStroke:    Qt.rgba(1, 1, 1, 0.65)
    readonly property color glassStrokeDim: Qt.rgba(1, 1, 1, 0.28)
    readonly property color glassInner:     Qt.rgba(0.0, 0.48, 0.80, 0.35)
    readonly property color text:      "#FFFFFF"
    readonly property color textDim:   Qt.rgba(1, 1, 1, 0.72)
    readonly property color textDark:  "#063A5A"
    readonly property color textShadow: Qt.rgba(0.0, 0.18, 0.35, 0.65)

    // ---- shape ----
    readonly property int radiusS: 10
    readonly property int radiusM: 18
    readonly property int radiusL: 28
    readonly property int radiusXL: 40

    // ---- type ----
    readonly property string fontUi: "Open Sans"
    readonly property string fontDisplay: "Nunito"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontIcon: "JetBrainsMono Nerd Font Propo"

    // ---- motion ----
    // animation intensity 0 (off) .. 2 (maximal), from settings
    readonly property real motion: Config.animationIntensity
    readonly property bool animate: motion > 0
    function ms(base) { return motion <= 0 ? 0 : Math.round(base / Math.max(0.5, Math.min(motion, 1.5))) }
    readonly property int fast: ms(160)
    readonly property int normal: ms(320)
    readonly property int slow: ms(650)
    readonly property int lazy: ms(1400)

    // perf: "max" | "balanced" | "eco". Power saver switches to eco by itself
    // (Settings › General can turn that off): at 180% animation the ambient
    // motion alone kept 1.2 CPU cores busy, and on a power-saver-clocked CPU
    // that made every app slow to start.
    readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property string perf: powerSaver && Config.data.ecoOnPowerSaver !== false ? "eco" : Config.performance
    // ambient = motion that loops forever on its own (sheens, swimming,
    // bobbing, bubbles). Eco pauses it; transitions and hovers still animate.
    readonly property bool ambient: animate && perf !== "eco"
    readonly property int fps: perf === "eco" ? 20 : perf === "balanced" ? 40 : 60

    // helpers
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function mix(a, b, k) {
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k,
                       a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k)
    }
}
