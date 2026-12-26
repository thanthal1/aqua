import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import QtQuick.Shapes
import qs.core
import qs.services
import qs.components

// The top bar: a floating glass shelf. The AQUA orb deliberately overhangs
// it (like the start orb of the era), workspaces are glowing spheres.
// settings.bar shapes it: top or bottom; a floating pill, attached to the
// edge (with curved "outer corners" flowing into the screen) or part of a
// frame round the screen (bar/BarFrame.qml); how round, how tall, whether it
// hides until the edge is touched; and which widgets sit where
// (bar/BarWidget.qml, arranged in Settings › Bar & dock).
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "aqua-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: !Ui.barBottom; bottom: Ui.barBottom; left: true; right: true }
    // room past the bar for its tooltips; only `hit` takes input
    implicitHeight: margin + barH + 40
    exclusiveZone: autoHide ? 0 : margin + barH + 4
    color: "transparent"

    readonly property int barH: Ui.barH
    readonly property int margin: Ui.barMargin
    readonly property bool bottom: Ui.barBottom
    readonly property bool full: Ui.barFull
    readonly property bool autoHide: Ui.barAutoHide
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]

    // keep awake: holding this stops the lock, screen-off and sleep timers
    IdleInhibitor { window: bar; enabled: Session.keepAwake && bar.primary }
    // the glass's top edge, inside this window
    readonly property int glassY: bottom ? height - margin - barH : margin

    // auto-hide: shown while the pointer is on it (or on the edge strip that
    // stays behind), and while something it opened is open
    // over the glass itself, or over one of its buttons (which take the hover)
    readonly property bool pointed: hover.hovered || within.hovered
    onPointedChanged: { Ui.barHover = pointed; if (!pointed && autoHide) holdOpen.restart() }
    readonly property bool shown: !autoHide || pointed || holdOpen.running || Ui.control || Ui.calendar || Ui.launcher
    onShownChanged: if (!shown) holdOpen.stop()
    Timer { id: holdOpen; interval: 700 }

    // compositor blur only behind the glass itself
    BackgroundEffect.blurRegion: Region {
        x: glass.x; y: shelf.y + glass.y; width: glass.width; height: glass.height; radius: glass.radius
    }
    mask: Region { item: hit }
    Item {
        id: hit
        x: 0; width: bar.width
        // hidden: a 3px strip at the screen edge; shown: the bar and the orb
        height: bar.shown ? bar.margin + bar.barH + 10 : 3
        y: bar.bottom ? bar.height - height : 0
        HoverHandler { id: hover }
    }
    Item {
    id: shelf
    HoverHandler { id: within }
    width: bar.width; height: bar.height
    y: bar.shown ? 0 : (bar.bottom ? 1 : -1) * (bar.margin + bar.barH + 24)
    Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }

    GlassPanel {
        id: glass
        x: bar.full ? 0 : bar.margin + (orb.visible ? 30 : 0); y: bar.glassY
        width: bar.width - x - bar.margin
        height: bar.barH
        radius: bar.full ? 0 : Theme.r(bar.barH / 2 * Ui.barRoundness)
        shadow: !bar.full
    }

    // outer corners: glass curving from an attached bar into the screen
    // (a framed bar's are the frame's own inner corners)
    component Fillet: Shape {
        id: fl
        property bool atLeft: true
        readonly property int r: Ui.cornerR
        readonly property real sx: atLeft ? 1 : -1                // toward the screen's middle
        readonly property real sy: bar.bottom ? -1 : 1             // away from the bar
        visible: Ui.outerCorners && !Ui.barFramed && r > 0
        width: r; height: r
        x: atLeft ? 0 : bar.width - r
        y: bar.bottom ? bar.glassY - r : bar.glassY + bar.barH
        preferredRendererType: Shape.CurveRenderer
        // corner of the screen, along the bar, round the curve, back up the edge
        readonly property real cx: atLeft ? 0 : r
        readonly property real cy: bar.bottom ? r : 0
        readonly property bool cw: atLeft === bar.bottom
        ShapePath {
            strokeWidth: -1
            fillColor: Ui.edgeGlass
            startX: fl.cx; startY: fl.cy
            PathLine { x: fl.cx + fl.sx * fl.r; y: fl.cy }
            PathArc { x: fl.cx; y: fl.cy + fl.sy * fl.r; radiusX: fl.r; radiusY: fl.r
                      direction: fl.cw ? PathArc.Clockwise : PathArc.Counterclockwise }
            PathLine { x: fl.cx; y: fl.cy }
        }
        // the glass's rim, carried round the curve
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.glassStroke; strokeWidth: 1
            startX: fl.cx + fl.sx * fl.r; startY: fl.cy
            PathArc { x: fl.cx; y: fl.cy + fl.sy * fl.r; radiusX: fl.r; radiusY: fl.r
                      direction: fl.cw ? PathArc.Clockwise : PathArc.Counterclockwise }
        }
    }
    Fillet { atLeft: true }
    Fillet { atLeft: false }

    // ---- left ----
    // the big orb launcher
    GlossOrb {
        id: orb
        visible: Config.data.bar.orb
        x: bar.full ? 6 + Ui.frameT : bar.margin; y: bar.glassY + (bar.barH - height) / 2 + 1
        width: bar.barH + 14; height: width
        color: Theme.accent; color2: Theme.ocean
        active: Ui.launcher
        sound: "swoosh"
        onClicked: Ui.launcher = !Ui.launcher
        onRightClicked: { Ui.popupName = bar.screen.name; Ui.control = !Ui.control }
        // spinning light ring
        Canvas {
            id: ring
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d"); c.reset()
                const r = width / 2 - 3
                const g = c.createConicalGradient(width / 2, height / 2, 0)
                g.addColorStop(0, "rgba(255,255,255,0.95)"); g.addColorStop(0.18, "rgba(185,237,115,0.0)")
                g.addColorStop(0.5, "rgba(255,255,255,0.0)"); g.addColorStop(0.62, "rgba(121,217,176,0.8)"); g.addColorStop(0.8, "rgba(255,255,255,0.0)")
                c.strokeStyle = g; c.lineWidth = 2.2
                c.beginPath(); c.arc(width / 2, height / 2, r, 0, Math.PI * 2); c.stroke()
            }
            // painted once, then turned: a turn every 6 seconds
            rotation: -Ui.barBeat * 60 % 360
        }
        // the AQUA mark: a droplet/leaf
        Glyph {
            anchors.centerIn: parent
            text: "󰖌"
            size: 28
            scale: orb.hovered ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Theme.fast } }
        }
    }

    // ---- the widgets, in three sections (settings.bar.left / center / right) ----
    readonly property int inset: 10 + Ui.frameT
    RowLayout {
        id: leftRow
        anchors { left: glass.left; verticalCenter: glass.verticalCenter }
        anchors.leftMargin: orb.visible ? orb.x + orb.width + 6 - glass.x : shelf.inset
        spacing: 10
        // gives way to the centre (or the right, with no centre)
        width: Math.max(0, Math.min(implicitWidth, (centerRow.visible ? centerRow.x : rightRow.x) - x - 16))
        Repeater { model: Config.data.barLeft; BarWidget { required property string modelData; wid: modelData; host: bar } }
    }
    RowLayout {
        id: centerRow
        visible: Config.data.barCenter.length > 0
        anchors { horizontalCenter: glass.horizontalCenter; verticalCenter: glass.verticalCenter }
        spacing: 10
        Repeater { model: Config.data.barCenter; BarWidget { required property string modelData; wid: modelData; host: bar } }
    }
    RowLayout {
        id: rightRow
        anchors { right: glass.right; rightMargin: shelf.inset - 2; verticalCenter: glass.verticalCenter }
        spacing: 6
        Repeater { model: Config.data.barRight; BarWidget { required property string modelData; wid: modelData; host: bar } }
    }
    }
}
