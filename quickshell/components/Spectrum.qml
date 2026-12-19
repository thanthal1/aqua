import QtQuick
import Quickshell.Services.Pipewire
import qs.core
import qs.services

// A live audio spectrum from PipeWire (noctalia-qs PwAudioSpectrum),
// drawn as glossy aqua->lime capsules. Falls flat when nothing plays.
Item {
    id: sp
    property int bars: 16
    property bool mirrored: false
    property real gap: 2

    PwAudioSpectrum {
        id: spectrum
        node: Audio.sink
        enabled: sp.visible && Theme.animate
        barCount: sp.bars
        frameRate: Math.min(Theme.fps, 45)
        smoothing: true
    }
    Row {
        anchors.fill: parent
        spacing: sp.gap
        Repeater {
            model: sp.bars
            Rectangle {
                required property int index
                readonly property real v: spectrum.values && spectrum.values.length > index ? Math.min(1, spectrum.values[index]) : 0
                width: (sp.width - sp.gap * (sp.bars - 1)) / sp.bars
                height: Math.max(2, sp.height * v)
                anchors.bottom: sp.mirrored ? undefined : parent.bottom
                anchors.verticalCenter: sp.mirrored ? parent.verticalCenter : undefined
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.ice }
                    GradientStop { position: 0.4; color: Theme.mix(Theme.accent, Theme.lime, index / sp.bars) }
                    GradientStop { position: 1; color: Theme.ocean }
                }
            }
        }
    }
}
