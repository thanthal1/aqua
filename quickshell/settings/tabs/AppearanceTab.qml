import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "Colour & glass"
        SettingRow { key: "accent"; label: "Accent colour"; stacked: true
            Swatches { value: Config.data.accent; onPicked: c => Config.set("accent", c) } }
        SettingRow { key: "transparency"; label: "Glass clarity"; description: "Frosted (left) to crystal clear (right)."
            ValueSlider { width: 300; value: Config.data.transparency; onMoved: v => Config.set("transparency", v) } }
        SettingRow { key: "motion"; label: "Animation"; description: "0% is still; 200% is maximal."
            ValueSlider { width: 300; to: 2; value: Config.data.animationIntensity; fill: Theme.mint; onMoved: v => Config.set("animationIntensity", v) } }
    }
    SettingsSection {
        title: "Wallpaper"
        SettingRow { key: "wallpaper"; label: "Wallpaper"; description: "Rotate through the collection, or keep one."; stacked: true
            Flow {
                width: 560; spacing: 6
                Pill { text: "Rotate all"; on: Config.data.wallpaper === "auto"; onClicked: Config.set("wallpaper", "auto") }
                Repeater { model: Wallpapers.names
                    Pill { required property string modelData; text: modelData; on: Config.data.wallpaper === modelData; onClicked: Config.set("wallpaper", modelData) } }
            }
        }
        SettingRow { key: "rotate"; label: "Change wallpaper every"
            ValueSlider { width: 300; from: 0.5; to: 12; step: 0.5; value: Config.data.rotateHours; fill: Theme.lime
                format: v => v < 1 ? Math.round(v * 60) + " min" : v + " h"; onMoved: v => Config.set("rotateHours", v) } }
        SettingRow { key: "weatherReactive"; label: "Wallpaper follows the weather"; description: "Rain on the glass when it rains, snow when it snows."
            AquaSwitch { checked: Config.data.weatherReactive; onToggled: Config.set("weatherReactive", !checked) } }
        SettingRow { key: "phase"; label: "Time of day"; description: "The light follows the real sun. Preview another time (middle-click the desktop does the same)."
            RowLayout {
                spacing: 6
                Label { text: Daylight.shownPhase + (Daylight.phaseOverride ? " (preview)" : ""); size: 12; Layout.preferredWidth: 110 }
                StudioButton { glyph: "󰖨"; text: "Next"; onClicked: Daylight.cyclePhase() }
                StudioButton { visible: Daylight.phaseOverride !== ""; text: "Follow the sun"; onClicked: Daylight.phaseOverride = "" }
            }
        }
    }
}
