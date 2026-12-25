pragma Singleton
import QtQuick
import Quickshell

// The pointer over the desktop, fed by the clear layer over the wallpaper. The pets'
// own window takes no input, so the wallpaper asks `host` (pets/Pets.qml)
// first: a press on a pet is the pet's, anything else is the wallpaper's.
Singleton {
    property real x: 800
    property real y: 500
    property bool onDesktop: false
    property var screen: null       // the screen it's over
    property var host: null         // the pets, once they're there
    function hostOn(s) { return host && host.visible && host.modelData === s ? host : null }
}
