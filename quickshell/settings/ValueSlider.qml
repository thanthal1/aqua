import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components

// A slider over a real range with its value shown beside it.
RowLayout {
    id: vs
    property real from: 0
    property real to: 1
    property real value: 0
    property real step: 0.01
    property string glyph: ""
    property color fill: Theme.accent
    property var format: v => Math.round(v * 100) + "%"
    signal moved(real v)
    spacing: 10
    implicitWidth: 300
    AquaSlider {
        Layout.fillWidth: true
        glyph: vs.glyph; fill: vs.fill
        value: (vs.value - vs.from) / (vs.to - vs.from)
        onMoved: v => vs.moved(Math.round((vs.from + v * (vs.to - vs.from)) / vs.step) * vs.step)
    }
    property int labelWidth: 54     // wider for labels like "70% · Full Aqua"
    Label { text: vs.format(vs.value); size: 12; Layout.preferredWidth: vs.labelWidth; horizontalAlignment: Text.AlignRight }
}
