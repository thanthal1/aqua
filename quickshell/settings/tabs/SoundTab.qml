import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "Output"
        SettingRow { key: "volume"; label: "Volume"
            RowLayout { spacing: 8
                MiniKey { glyph: Audio.glyph; on: Audio.muted; onClicked: Audio.toggleMute() }
                ValueSlider { Layout.preferredWidth: 280; to: 1.5; value: Audio.volume; glyph: ""; onMoved: v => Audio.setVolume(v) } } }
        SettingRow { key: "output"; label: "Output device"; description: Audio.sinks.length ? "" : "No outputs found"; stacked: true
            Column {
                width: 560; spacing: 4
                Repeater { model: Audio.sinks
                    DeviceChoice { required property var modelData; width: parent.width; node: modelData; current: Audio.sink === modelData; onPicked: Audio.setSink(modelData)
                        glyph: /hdmi|displayport/i.test(Audio.label(modelData)) ? "󰡁" : /headphone|headset/i.test(Audio.label(modelData)) ? "󰋋" : "󰓃" } }
            }
        }
    }
    SettingsSection {
        title: "Input"
        SettingRow { key: "inputVolume"; label: "Microphone volume"; visible: Audio.source !== null
            RowLayout { spacing: 8
                MiniKey { glyph: Audio.inputMuted ? "󰍭" : "󰍬"; on: Audio.inputMuted; onClicked: Audio.toggleInputMute() }
                ValueSlider { Layout.preferredWidth: 280; to: 1.5; value: Audio.inputVolume; fill: Theme.mint; onMoved: v => Audio.setInputVolume(v) } } }
        SettingRow { key: "input"; label: "Input device"; description: Audio.sources.length ? "" : "No microphones found"; stacked: true
            Column {
                width: 560; spacing: 4
                Repeater { model: Audio.sources
                    DeviceChoice { required property var modelData; width: parent.width; node: modelData; current: Audio.source === modelData; glyph: "󰍬"; onPicked: Audio.setSource(modelData) } }
            }
        }
    }
    SettingsSection {
        title: "Desktop sounds"
        description: "AQUA's bubbles, drops and chimes."
        SettingRow { key: "sounds"; label: "Desktop sounds"
            AquaSwitch { checked: Config.data.sounds; onToggled: Config.set("sounds", !checked) } }
        SettingRow { key: "soundVolume"; label: "Desktop sound volume"; visible: Config.data.sounds
            RowLayout { spacing: 8
                ValueSlider { Layout.preferredWidth: 260; value: Config.data.soundVolume; fill: Theme.lime; onMoved: v => Config.set("soundVolume", v) }
                StudioButton { glyph: "󰐊"; text: "Test"; onClicked: Sound.play("bubble") } } }
        SettingRow { key: "typingSounds"; label: "Typing sounds"; visible: Config.data.sounds
            description: "A soft bubble pop for every key you type, in any app (shortcuts stay quiet). Only the kind of key is used to pick a sound; nothing you type is recorded."
            AquaSwitch { checked: Config.data.typingSounds; onToggled: Config.set("typingSounds", !checked) } }
        SettingRow { key: "typingVolume"; label: "Typing volume"; visible: Config.data.sounds && Config.data.typingSounds
            RowLayout { spacing: 8
                ValueSlider { Layout.preferredWidth: 260; value: Config.data.typingVolume; fill: Theme.mint; onMoved: v => Config.set("typingVolume", v) }
                StudioButton { glyph: "󰐊"; text: "Test"; onClicked: Sound.demoTyping() } } }
    }
}
