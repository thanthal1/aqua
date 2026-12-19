import QtQuick
import qs.core

// A Nerd Font icon with the embossed, light-from-above look.
Text {
    property real size: 16
    font.family: Theme.fontIcon
    font.pixelSize: size
    color: Theme.text
    style: Text.Raised
    styleColor: Theme.alpha(Theme.abyss, 0.5)
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
