import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.core
import qs.services

// Zune / WMP-flavoured now-playing card: album art on a glass plinth with
// its reflection, a live spectrum, glossy transport orbs.
GlassPanel {
    id: card
    radius: Theme.r(24)
    shadow: false
    deep: true
    implicitHeight: 150

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14
        Item {
            Layout.preferredWidth: 96; Layout.preferredHeight: 120
            Rectangle {
                id: artFrame
                width: 96; height: 96; radius: Theme.r(16)
                clip: true
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.accent }
                    GradientStop { position: 1; color: Theme.ocean }
                }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
                Image {
                    id: art
                    anchors.fill: parent; anchors.margins: 1
                    source: Media.art
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                }
                MultiEffect {
                    anchors.fill: art
                    source: art
                    maskEnabled: true
                    maskSource: artMask
                    visible: Media.art.length > 0
                }
                Item { id: artMask; anchors.fill: parent; layer.enabled: true; visible: false
                    Rectangle { anchors.fill: parent; radius: Theme.r(15) } }
                Glyph { anchors.centerIn: parent; text: "󰝚"; size: 40; visible: !Media.art }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
                    height: parent.height * 0.45; radius: Theme.r(14)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.5) * Theme.glassGloss) }
                        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) }
                    }
                }
            }
            // reflection
            ShaderEffectSource {
                y: 98; width: 96; height: 22
                sourceItem: artFrame
                sourceRect: Qt.rect(0, 74, 96, 22)
                transform: Scale { yScale: -1; origin.y: 11 }
                opacity: 0.3
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Label { text: Media.title || "Nothing playing"; size: 15; font.weight: Font.Bold; Layout.fillWidth: true }
            Label { text: Media.artist; size: 12; color: Theme.textDim; Layout.fillWidth: true }
            Spectrum { Layout.fillWidth: true; Layout.preferredHeight: 26; bars: 20 }
            RowLayout {
                spacing: 10
                GlossOrb { Layout.preferredWidth: 32; Layout.preferredHeight: 32; glyph: "󰒮"; glyphSize: 14; color: Theme.sky; onClicked: Media.prev() }
                GlossOrb { Layout.preferredWidth: 42; Layout.preferredHeight: 42; glyph: Media.playing ? "󰏤" : "󰐊"; glyphSize: 20; onClicked: Media.toggle() }
                GlossOrb { Layout.preferredWidth: 32; Layout.preferredHeight: 32; glyph: "󰒭"; glyphSize: 14; color: Theme.sky; onClicked: Media.next() }
            }
        }
    }
}
