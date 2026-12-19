import QtQuick
import qs.core

// Body text: white, with a soft deep-blue shadow so it reads on any glass.
Text {
    property real size: 13
    property bool display: false
    font.family: display ? Theme.fontDisplay : Theme.fontUi
    font.pixelSize: size
    color: Theme.text
    style: Text.Raised
    styleColor: Theme.textShadow
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
