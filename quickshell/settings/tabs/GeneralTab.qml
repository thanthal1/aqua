import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    spacing: 18
    SettingsSection {
        title: "You"
        SettingRow { key: "profilePicture"; label: "Profile picture"
            description: UserInfo.faceError || "Shown in the control centre, on the lock screen and at login. Saved as ~/.face, which other apps read too."
            RowLayout { spacing: 14
                GlossOrb { Layout.preferredWidth: 64; Layout.preferredHeight: 64; color: Theme.mint; color2: Theme.teal
                           image: UserInfo.face; glyph: UserInfo.face ? "" : "󰀄"; glyphSize: 30; sound: ""
                           onClicked: UserInfo.chooseFace() }
                StudioButton { glyph: "󰋩"; text: UserInfo.settingFace ? "Cropping…" : UserInfo.face ? "Change…" : "Choose…"; primary: true
                               onClicked: UserInfo.chooseFace() }
                StudioButton { visible: UserInfo.face !== ""; glyph: "󰆴"; text: "Remove"; onClicked: UserInfo.removeFace() } } }
    }
    SettingsSection {
        title: "Time & weather"
        SettingRow { key: "clock24"; label: "24-hour clock"; description: "The bar, the lock screen and the clock gadgets."
            AquaSwitch { checked: Config.data.use24h; onToggled: Config.set("use24h", !checked) } }
        SettingRow { key: "units"; label: "Units"; description: "Temperatures and wind speeds."
            Choice { options: [{ v: "metric", t: "°C · km/h" }, { v: "imperial", t: "°F · mph" }]; value: Config.data.units; onPicked: v => Config.set("units", v) } }
        SettingRow { key: "location"; label: "Weather location"; description: "A city, or \"lat,lon\". Leave empty to guess from your connection."
            AquaField { width: 240; text: Config.data.weatherLocation; placeholder: "Automatic"
                onAccepted: Config.set("weatherLocation", text.trim())
                onFocusedChanged: if (!focused && text.trim() !== Config.data.weatherLocation) Config.set("weatherLocation", text.trim()) } }
    }
    SettingsSection {
        title: "Screenshots and recording"
        description: "Print or Mod+Shift+S opens the capture bar on Screenshot; Ctrl+Print or Mod+Shift+R opens it on Record (and stops a recording). Tab switches between them."
        SettingRow { key: "shotFolder"; label: "Screenshots saved to"; description: Recorder.shotFolder.replace(Quickshell.env("HOME"), "~") + "  ·  each one is also copied, ready to paste"
            Pill { text: "Open folder"; onClicked: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", Recorder.shotFolder]) } }
        SettingRow { key: "recordAudio"; label: "Recording sound"; description: "\u201cWhat's playing\u201d records what you hear and leaves your headphones alone. A Bluetooth headset's own microphone switches it to call quality while recording."
            Choice { options: [{ v: "off", t: "None" }, { v: "system", t: "What's playing" }, { v: "mic", t: "Microphone" }]; value: Config.data.recordAudio || "system"; onPicked: v => Config.set("recordAudio", v) } }
        SettingRow { key: "recordCountdown"; label: "Count in before recording"; description: "A 3-2-1 bubble before the recording starts."
            AquaSwitch { checked: Config.data.recordCountdown !== false; onToggled: Config.set("recordCountdown", !checked) } }
        SettingRow { key: "recordFolder"; label: "Recordings saved to"; description: Recorder.folder.replace(Quickshell.env("HOME"), "~")
            Pill { text: "Open folder"; onClicked: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", Recorder.folder]) } }
    }
    SettingsSection {
        title: "Clipboard"
        SettingRow { key: "clipboardHistory"; label: "Clipboard history"
            description: "Type ; in the launcher for the last 50 things you copied. Kept in memory only, never saved; passwords from password managers are skipped."
            AquaSwitch { checked: Config.data.clipboardHistory; onToggled: Config.set("clipboardHistory", !checked) } }
        SettingRow { key: "clipboardClear"; label: "Forget it all"; visible: Config.data.clipboardHistory
            StudioButton { glyph: "󰃢"; text: "Clear history (" + Clipboard.items.length + ")"; onClicked: Clipboard.clear() } }
    }
    SettingsSection {
        title: "Effects and speed"
        SettingRow { key: "performance"; label: "Effects"; description: Config.data.performance === "max" ? "Everything moves, behind your windows too. The most to look at, and the most work for your computer."
                : Config.data.performance === "eco" ? "The most left for games and other apps: no drifting, swimming or bubbles, and nothing moves behind windows. Windows and buttons still animate, and it never slows the computer itself."
                : "The middle ground. Behind windows the wallpaper keeps moving, and the bubbles, gadgets and pets rest until you can see them."
            Choice { options: [{ v: "eco", t: "Reduced" }, { v: "balanced", t: "Standard" }, { v: "max", t: "Full" }]; value: Config.data.performance; onPicked: v => Config.set("performance", v) } }
        SettingRow { key: "ecoOnPowerSaver"; label: "Reduce effects in Power saver"; description: Theme.reducedByPower ? "On now: the computer is in Power saver, so effects are reduced whatever you chose above." : "Power saver is the computer's own mode, and slows it down to save energy. AQUA can reduce its effects along with it."
            AquaSwitch { checked: Config.data.ecoOnPowerSaver !== false; onToggled: Config.set("ecoOnPowerSaver", !checked) } }
        SettingRow { key: "terminalReady"; label: "Keep the terminal ready"; description: "One kitty waits in the background, so terminals open at once. It uses about 80 MB of memory. Off from the next login."
            AquaSwitch { checked: Config.data.terminalReady !== false; onToggled: Config.set("terminalReady", !checked) } }
    }
}
