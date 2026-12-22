import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.core

// settings.bar.shape = "framed": the bar carries on round the screen as a
// thin glass frame (settings.bar.frame px), its inner corners rounded
// (settings.bar.outerCorners), so the desktop sits in a rounded window.
// One overlay draws it, taking no input; three invisible strips reserve its
// width at the other edges, so windows stay inside it.
Scope {
    id: f
    required property var modelData
    readonly property int t: Ui.frameT
    readonly property int r: Ui.outerCorners ? Ui.cornerR : 0
    readonly property bool bottom: Ui.barBottom

    component Spacer: PanelWindow {
        screen: f.modelData
        WlrLayershell.namespace: "aqua-frame-space"
        WlrLayershell.layer: WlrLayer.Top
        color: "transparent"
        exclusiveZone: f.t
        mask: Region {}
        implicitWidth: f.t; implicitHeight: f.t
    }
    Spacer { anchors { left: true; top: true; bottom: true } }
    Spacer { anchors { right: true; top: true; bottom: true } }
    Spacer { anchors { left: true; right: true; top: f.bottom; bottom: !f.bottom } }

    PanelWindow {
        id: w
        screen: f.modelData
        WlrLayershell.namespace: "aqua-frame"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region {}

        // the bar's own edge, and the frame's inner opening
        readonly property int barEdge: f.bottom ? height - Ui.barH : Ui.barH
        readonly property int top: f.bottom ? 0 : barEdge
        readonly property int bot: f.bottom ? barEdge : height
        readonly property real ix: f.t
        readonly property real iy: f.bottom ? f.t : barEdge
        readonly property real iw: width - 2 * f.t
        readonly property real ih: (f.bottom ? barEdge : height - f.t) - iy

        BackgroundEffect.blurRegion: Region {
            Region { x: 0; y: w.top; width: f.t; height: w.bot - w.top }
            Region { x: w.width - f.t; y: w.top; width: f.t; height: w.bot - w.top }
            Region { x: 0; y: f.bottom ? 0 : w.height - f.t; width: w.width; height: f.t }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // the band between the screen's edge and the rounded opening
            ShapePath {
                fillRule: ShapePath.OddEvenFill
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; y1: 0; x2: w.width; y2: 0
                    GradientStop { position: 0; color: Ui.edgeGlass }
                    GradientStop { position: 0.5; color: Theme.alpha(Ui.edgeGlass, Ui.edgeGlass.a * 0.85) }
                    GradientStop { position: 1; color: Ui.edgeGlass }
                }
                PathRectangle { x: 0; y: w.top; width: w.width; height: w.bot - w.top }
                PathRectangle { x: w.ix; y: w.iy; width: w.iw; height: w.ih; radius: f.r }
            }
            // a white rim round the opening, like the glass's own edge
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.glassStroke; strokeWidth: 1
                PathRectangle { x: w.ix + 0.5; y: w.iy + 0.5; width: w.iw - 1; height: w.ih - 1; radius: Math.max(0, f.r - 0.5) }
            }
        }
    }
}
