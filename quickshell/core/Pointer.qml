pragma Singleton
import QtQuick
import Quickshell

// Last known pointer position over the desktop (fed by the wallpaper's
// MouseArea) — the cat chases it, the jellyfish shy away from it.
Singleton {
    property real x: 800
    property real y: 500
    property bool onDesktop: false
}
