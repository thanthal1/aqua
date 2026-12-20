import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// Digital photo frame: a pearl-white plastic frame, a screen showing
// ~/Pictures with a glare across it, a next key and a power LED.
Gadget {
    id: g
    name: "photo"
    width: 276; height: 210
    glass: false
    property var photos: []
    property int idx: 0
    Process {
        running: true
        command: ["sh", "-c", "find \"$HOME/Pictures\" -maxdepth 3 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | shuf | head -200"]
        stdout: StdioCollector { onStreamFinished: g.photos = text.split("\n").filter(s => s) }
    }
    Timer { interval: 45000; running: g.photos.length > 1; repeat: true; onTriggered: { g.idx = (g.idx + 1) % g.photos.length; Sound.play("drop", 0.2) } }
    AeroBody {
        anchors.fill: parent
        kind: "rounded"; radius: Theme.r(30)
        color: "#CFEAFB"; light: "#FFFFFF"; shade: "#7FAFD3"
        specularHeight: 0.3; specularInset: 0.05
        Item {
            id: pic
            x: 16; y: 14; width: parent.width - 32; height: parent.height - 50
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: m; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Rectangle { anchors.fill: parent; color: "#06204A" }
            Image {
                anchors.fill: parent
                source: g.photos.length ? "file://" + g.photos[g.idx] : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize: Qt.size(520, 380)
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 600 } }
            }
            Rectangle {
                width: parent.width; height: parent.height * 0.45
                gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.30) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) } }
            }
            Text { anchors.centerIn: parent; visible: !g.photos.length; text: "Add photos to ~/Pictures"; color: "#BFE8FF"; font.family: Theme.fontUi; font.pixelSize: 12 }
        }
        Item { id: m; anchors.fill: pic; layer.enabled: true; visible: false; Rectangle { anchors.fill: parent; radius: Theme.r(16) } }
        Rectangle { anchors.fill: pic; anchors.margins: -2; radius: Theme.r(18); color: "transparent"; border.width: 2; border.color: Qt.rgba(0.2, 0.45, 0.7, 0.45) }
        AeroLed { x: 24; y: parent.height - 24; color: "#5CFF6A" }
        Text {
            x: (parent.width - width) / 2; y: parent.height - 28
            text: "AQUAFRAME"
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 9; font.letterSpacing: 3
            color: Qt.rgba(0.1, 0.35, 0.6, 0.45)
        }
        AeroButton { width: 24; height: 24; x: parent.width - 42; y: parent.height - 32; glyph: "󰒭"; glyphSize: 12; sound: "drop"
            onClicked: g.idx = (g.idx + 1) % Math.max(1, g.photos.length) }
    }
}
