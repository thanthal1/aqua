import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.core

// A recessed dot-matrix LCD set in a glossy white bezel.
// Draw its contents in white (LcdText, Rectangles, Canvas…): alpha is
// "ink". The dotmatrix shader turns it into real LCD pixels with faint
// unlit dots, a VFD-style glow sits behind, and a curved glare streak
// sits on the glass.
Item {
    id: lcd
    property real cell: 2.6                       // dot pitch (px)
    property color ink: "#D4F6FF"
    property color unlit: Qt.rgba(0.70, 0.90, 1.0, 0.11)
    property color screenTop: "#0A3F9E"
    property color screenBottom: "#2A8CEB"
    property real colorize: 0                     // 1 = keep content colours
    property real bezel: 7
    property real radius: 22
    property real cushion: 0                      // 0..1: top/bottom edges bow outward
    property real pad: 8
    property bool glare: true
    default property alias content: ink.data
    readonly property real innerWidth: screen.width - 2 * pad
    readonly property real innerHeight: screen.height - 2 * pad
    readonly property int cols: ink.cols
    readonly property int rows: ink.rows

    function screenSvg(w, h, r, k) {
        const b = h * 0.09 * k
        return `M ${r},${b} Q ${w / 2},${-b} ${w - r},${b} Q ${w},${b} ${w},${b + r} L ${w},${h - b - r} `
             + `Q ${w},${h - b} ${w - r},${h - b} Q ${w / 2},${h + b} ${r},${h - b} Q 0,${h - b} 0,${h - b - r} `
             + `L 0,${b + r} Q 0,${b} ${r},${b} Z`
    }

    // bezel: glossy white moulding
    Shape {
        anchors.fill: parent
        anchors.margins: -1
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0.1, 0.3, 0.55); shadowBlur: 0.5; shadowVerticalOffset: 3 }
        ShapePath {
            strokeColor: Qt.rgba(1, 1, 1, 0.95); strokeWidth: 1.2
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: lcd.height
                GradientStop { position: 0.0; color: "#FFFFFF" }
                GradientStop { position: 0.45; color: "#E4F5FF" }
                GradientStop { position: 0.55; color: "#BCE0F7" }
                GradientStop { position: 1.0; color: "#EAF8FF" }
            }
            PathSvg { path: lcd.screenSvg(lcd.width + 2, lcd.height + 2, lcd.radius + lcd.bezel, lcd.cushion) }
        }
    }

    Item {
        id: screen
        anchors.fill: parent
        anchors.margins: lcd.bezel
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: screenMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: lcd.screenTop }
                GradientStop { position: 1.0; color: lcd.screenBottom }
            }
        }
        // recess: inner shadow under the top bezel lip
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: parent.height * 0.22
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0.02, 0.12, 0.65) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        // content → dots
        Item {
            id: ink
            property real cell: lcd.cell
            readonly property int cols: Math.floor(width / cell)
            readonly property int rows: Math.floor(height / cell)
            x: lcd.pad; y: lcd.pad
            width: lcd.innerWidth; height: lcd.innerHeight
        }
        ShaderEffectSource { id: tex; sourceItem: ink; hideSource: true; live: true; smooth: false }
        // phosphor glow behind the dots
        MultiEffect {
            x: ink.x; y: ink.y; width: ink.width; height: ink.height
            source: tex
            blurEnabled: true; blur: 0.7; blurMax: 16
            colorization: lcd.colorize > 0.5 ? 0 : 1; colorizationColor: lcd.ink
            opacity: 0.45
        }
        ShaderEffect {
            x: ink.x; y: ink.y; width: ink.width; height: ink.height
            property var source: tex
            property size size: Qt.size(width, height)
            property real cell: lcd.cell
            property real colorize: lcd.colorize
            property color lit: lcd.ink
            property color unlit: lcd.unlit
            fragmentShader: Qt.resolvedUrl("shaders/dotmatrix.frag.qsb")
        }
        // glare across the glass
        Shape {
            visible: lcd.glare
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0; strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0; y1: 0; x2: 0; y2: screen.height * 0.55
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.30) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.04) }
                }
                startX: 0; startY: 0
                PathLine { x: screen.width; y: 0 }
                PathLine { x: screen.width; y: screen.height * 0.26 }
                PathQuad { x: 0; y: screen.height * 0.50; controlX: screen.width * 0.45; controlY: screen.height * 0.30 }
                PathLine { x: 0; y: 0 }
            }
        }
    }
    Item {
        id: screenMask
        anchors.fill: screen
        visible: false
        layer.enabled: true
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath { fillColor: "black"; strokeWidth: 0; strokeColor: "transparent"
                PathSvg { path: lcd.screenSvg(screenMask.width, screenMask.height, lcd.radius, lcd.cushion) } }
        }
    }
}
