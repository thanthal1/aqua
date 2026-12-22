import QtQuick
import qs.core

// The body of AQUA's own windows (Settings, setup, What's new): deep glass,
// dark enough to read text on over any wallpaper, with a gloss along the top.
// niri frosts what's behind it: the window's title must be in the rule for
// the shell's own windows in niri/aqua.kdl.
Rectangle {
    property bool solid: false      // less see-through, for windows that are mostly text
    radius: Theme.r(22)
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.alpha(Theme.deep, solid ? 0.90 : 0.78) }
        GradientStop { position: 0.5; color: solid ? Theme.alpha(Theme.mix(Theme.deep, Theme.ocean, 0.45), 0.88) : Theme.alpha(Theme.ocean, 0.60) }
        GradientStop { position: 1; color: Theme.alpha(Theme.deep, solid ? 0.94 : 0.86) }
    }
    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
    Rectangle {
        x: 1; y: 1; width: parent.width - 2; height: 80; radius: Theme.r(21)
        gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.28 * Theme.glassGloss) } GradientStop { position: 1; color: "#00FFFFFF" } }
    }
}
