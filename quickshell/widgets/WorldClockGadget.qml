import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import qs.core
import qs.services
import qs.components

// World time: a slim plastic unit with a three-line LCD, a sun or moon
// beside each city.
Gadget {
    id: g
    name: "worldClock"
    readonly property var cities: (Config.data.worldClocks || []).slice(0, 4)
    width: 252; height: 44 + cities.length * 22
    glass: false
    SystemClock { id: clock; precision: SystemClock.Minutes }
    function local(tz) {
        const o = WorldTime.offsets[tz]
        if (o === undefined) return null
        return new Date(clock.date.getTime() + (clock.date.getTimezoneOffset() + o) * 60000)
    }
    AeroBody {
        anchors.fill: parent
        kind: "rounded"; radius: Theme.r(26)
        color: Theme.mix(Theme.teal, Theme.accent, 0.5)
        specularHeight: 0.42
        AeroLcd {
            id: lcd
            x: 12; y: 10; width: parent.width - 24; height: parent.height - 20
            radius: Theme.r(14); cell: 1.7; pad: 7; bezel: 6
            Repeater {
                model: g.cities
                Item {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property var d: g.local(modelData.tz)
                    readonly property real cell: lcd.cell
                    readonly property bool day: d ? d.getHours() >= 7 && d.getHours() < 19 : true
                    LcdText { col: 1; row: rowItem.index * 12; text: (rowItem.day ? "☀ " : "☾ ") + rowItem.modelData.name }
                    LcdText { col: lcd.cols - dotsWide - 1; row: rowItem.index * 12
                        text: rowItem.d ? (Config.data.use24h ? Qt.formatTime(rowItem.d, "HH:mm") : Qt.formatTime(rowItem.d, "h:mmAP")) : "--:--" }
                }
            }
        }
    }
}
