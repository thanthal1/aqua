import QtQuick
import qs.core
import qs.services

// A live audio spectrum (services/AudioBars: PipeWire on the noctalia-qs
// fork, cava elsewhere), drawn as glossy aqua->lime capsules. Falls flat
// when nothing plays.
Item {
    id: sp
    property int bars: 16
    property bool mirrored: false
    property real gap: 2

    readonly property var levels: AudioBars.bars(sp.bars)
    readonly property string who: "spectrum-" + Math.random()
    property bool onDesktop: false      // part of a gadget: rests behind windows
    readonly property bool wanted: visible && !(onDesktop && Ui.desktopCovered)
    onWantedChanged: wanted ? AudioBars.use(who) : AudioBars.unuse(who)
    Component.onCompleted: if (wanted) AudioBars.use(who)
    Component.onDestruction: AudioBars.unuse(who)
    Row {
        anchors.fill: parent
        spacing: sp.gap
        Repeater {
            model: sp.bars
            Rectangle {
                required property int index
                readonly property real v: sp.levels[index] ?? 0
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
