import QtQuick
import qs.components

// One of niri's options that is on or off.
NiriRow {
    id: ns
    AquaSwitch { checked: ns.value === true; onToggled: ns.set(!checked) }
}
