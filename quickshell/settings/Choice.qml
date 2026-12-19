import QtQuick
import qs.components

// A row of pills, one of which is picked. options: [{v, t}]
Row {
    id: c
    property var options: []
    property var value
    signal picked(var v)
    spacing: 6
    Repeater {
        model: c.options
        Pill { required property var modelData; text: modelData.t; on: c.value === modelData.v; onClicked: c.picked(modelData.v) }
    }
}
