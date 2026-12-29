import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components

// Under a page of niri's options: what's wrong, if anything, and a way back.
ColumnLayout {
    id: nz
    property var options: []
    Layout.fillWidth: true
    spacing: 8
    Label {
        visible: !NiriOptions.included
        text: "Your niri config doesn't include AQUA's (aqua.kdl), so these can't be changed here."
        size: 12; color: Theme.coral; wrapMode: Text.WordWrap; Layout.fillWidth: true
    }
    Label {
        visible: NiriOptions.error !== ""
        text: "niri didn't take the last change, so the previous settings stay.\n" + NiriOptions.error
        size: 12; color: Theme.coral; wrapMode: Text.WordWrap; Layout.fillWidth: true
    }
    StudioButton {
        visible: NiriOptions.changed(nz.options)
        glyph: "󰑓"; text: "Put these back"
        onClicked: NiriOptions.reset(nz.options)
    }
}
