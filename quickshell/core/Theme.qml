pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// AQUA design tokens. Every colour, radius, font and timing in the shell
// comes from here, and here comes from the active style pack (Style.qml),
// so the whole desktop can change style from settings.json.
Singleton {
    id: t

    // Every value below comes from the active style pack (core/Style.qml).
    readonly property var pack: Style.pack
    // a colour from a pack: "#RRGGBB" / "#AARRGGBB", or [r, g, b(, a)] in 0..1
    function col(v) { return Array.isArray(v) ? Qt.rgba(v[0], v[1], v[2], v.length > 3 ? v[3] : 1) : v }
    readonly property var pal: pack.palette
    readonly property var mat: pack.glass

    // ---- colours from the wallpaper (settings.wallpaperColours) ----
    // the style's blue family turns by the angle between the style's own
    // accent and the wallpaper's colour; greens, gold and coral stay
    readonly property var wall: Config.data.wallpaperColours && Config.data.wallColours && Config.data.wallColours.accent ? Config.data.wallColours : null
    function hueOf(c) { const q = Qt.lighter(c, 1.0); return q.hslHue < 0 ? 0 : q.hslHue * 360 }
    readonly property real wallShift: wall ? ((((wall.hue - hueOf(col(pack.accent || pal.aqua))) % 360) + 540) % 360 - 180) : 0
    function turned(v) {
        const q = Qt.lighter(col(v), 1.0)
        if (!wallShift || q.hslHue < 0 || q.hslSaturation < 0.08) return q
        return Qt.hsla((((q.hslHue * 360 + wallShift) % 360) + 360) % 360 / 360, q.hslSaturation, q.hslLightness, q.a)
    }

    // ---- the palette ----
    readonly property color aqua:  turned(pal.aqua)
    readonly property color ocean: turned(pal.ocean)
    readonly property color mint:  col(pal.mint)
    readonly property color lime:  col(pal.lime)
    readonly property color ice:   turned(pal.ice)
    readonly property color glass: col(pal.glass)
    readonly property color teal:  turned(pal.teal)
    readonly property color sky:   turned(pal.sky)

    // deeper supporting tones
    readonly property color abyss:   turned(pal.abyss)
    readonly property color deep:    turned(pal.deep)
    readonly property color sunGold: col(pal.sunGold)
    readonly property color coral:   col(pal.coral)

    // accent is configurable (settings.json "accent"); choosing a style sets it
    readonly property color accent: wall ? wall.accent : Config.accent
    readonly property color accent2: wall ? wall.accent2 : Config.accentSecondary

    // ---- glass ----
    // transparency 0..1 from settings; 1 = most see-through
    readonly property real clarity: Config.transparency
    // how far the clarity slider may thin the glass: light glass needs a floor
    // or dark text loses its contrast over a dark wallpaper
    readonly property color glassFill:      Qt.rgba(mat.tint[0], mat.tint[1], mat.tint[2], mat.alpha - clarity * mat.clarity)
    readonly property color glassFillDeep:  Qt.rgba(mat.deep[0], mat.deep[1], mat.deep[2], mat.deepAlpha - clarity * mat.clarity * 1.25)
    readonly property color glassStroke:    col(mat.stroke)
    readonly property color glassStrokeDim: col(mat.strokeDim)
    readonly property color glassInner:     col(mat.inner)
    readonly property color glassShadow:    col(mat.shadow)
    readonly property real glassGloss: mat.gloss        // 0 = no reflection
    readonly property real glassGlow: mat.glow          // 0 = no accent light at the bottom
    readonly property real glassRim: mat.rim
    readonly property real glassGradient: mat.gradient  // 0 = flat colour
    readonly property color text:      col(pal.text)
    readonly property color textDim:   col(pal.textDim)
    readonly property color textDark:  col(pal.textDark)
    readonly property color onAccent:  col(pal.onAccent)    // text on an accent-filled button
    readonly property bool lightGlass: pack.light === true  // dark text on light glass (Zen, Metro, DORFic)
    readonly property color textShadow: col(pal.textShadow)

    // ---- shape ----
    readonly property real radiusScale: pack.shape.radius
    // a corner radius in this style; at scale 1 exactly what was asked for
    function r(base) { return radiusScale === 1 ? base : Math.round(base * radiusScale) }
    readonly property int radiusS: r(10)
    readonly property int radiusM: r(18)
    readonly property int radiusL: r(28)
    readonly property int radiusXL: r(40)

    // ---- type ----
    readonly property string fontUi: pack.type.ui
    readonly property string fontDisplay: pack.type.display
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontIcon: "JetBrainsMono Nerd Font Propo"

    // ---- the wallpaper's particles, the sound voice ----
    readonly property string particles: pack.particles.kind
    readonly property string soundVoice: pack.sounds || ""

    // ---- motion ----
    // animation intensity 0 (off) .. 2 (maximal), from settings
    readonly property real motion: Config.animationIntensity
    readonly property bool animate: motion > 0
    // the pack's speed: 1 = AQUA's own, below 1 is slower and calmer
    readonly property real speed: pack.motion.speed
    function ms(base) { return motion <= 0 ? 0 : Math.round(base / speed / Math.max(0.5, Math.min(motion, 1.5))) }
    readonly property int fast: ms(160)
    readonly property int normal: ms(320)
    readonly property int slow: ms(650)
    readonly property int lazy: ms(1400)

    // perf: "max" | "balanced" | "eco"; Settings calls them Full, Standard
    // and Reduced effects. Power saver switches to eco by itself
    // (Settings › General can turn that off): at 180% animation the ambient
    // motion alone kept 1.2 CPU cores busy, and on a power-saver-clocked CPU
    // that made every app slow to start.
    readonly property bool powerSaver: PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property bool reducedByPower: powerSaver && Config.data.ecoOnPowerSaver !== false
    readonly property string perf: reducedByPower ? "eco" : Config.performance
    // ambient = motion that loops forever on its own (sheens, swimming,
    // bobbing, bubbles). Eco pauses it; transitions and hovers still animate.
    readonly property bool ambient: animate && perf !== "eco"
    // the same, for what lives on the desktop: also rests behind windows
    // (the Studio previews gadgets, so they keep moving while it's open)
    readonly property bool desktopAmbient: ambient && (!Ui.desktopCovered || Ui.studio)
    // A slow shared clock, in seconds, for the bar's endless little motions.
    // An animation of its own redraws the bar, and the blur behind it, at
    // the screen's full rate; these are slow enough not to need it.
    property real beat: 0
    Timer {
        interval: perf === "max" ? 33 : 66
        running: ambient && !Session.locked && !Ui.fullscreen
        repeat: true
        onTriggered: beat = (beat + interval / 1000) % 86400
    }
    readonly property int fps: perf === "eco" ? 20 : perf === "balanced" ? 40 : 60

    // helpers
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function mix(a, b, k) {
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k,
                       a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k)
    }
}
