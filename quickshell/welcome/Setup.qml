import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings

// First-run setup: a few choices, once, on a new install. install.sh's
// default settings.json says setupDone: false; an existing settings file
// without the key counts as done, so people updating never see it.
// Again any time: qs -c aqua ipc call aqua setup
Scope {
    Loader {
        active: Ui.setup
        sourceComponent: FloatingWindow {
            id: win
            title: "Welcome to AQUA"
            visible: true
            color: "transparent"
            implicitWidth: 780; implicitHeight: 560
            minimumSize: Qt.size(700, 520)
            onClosed: win.finish()
            property int page: 0
            readonly property int pages: 5
            function finish() { Config.set("setupDone", true); Ui.setup = false }

            WindowGlass { anchors.fill: parent; solid: true }
            ColumnLayout {
                anchors { fill: parent; margins: 36 }
                spacing: 18

                // dots: where you are
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8
                    Repeater {
                        model: win.pages
                        Rectangle {
                            required property int index
                            width: index === win.page ? 26 : 10; height: 10; radius: Theme.r(5)
                            color: index <= win.page ? Theme.accent : Qt.rgba(1, 1, 1, 0.3)
                            Behavior on width { NumberAnimation { duration: Theme.fast } }
                        }
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: ["Welcome to AQUA", "Pick a style", "The bar and the dock", "A few extras", "You're set"][win.page]
                    display: true; size: 30; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter
                }
                Label {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: Qt.rgba(1, 1, 1, 0.9)
                    text: [
                        "A Frutiger Aero desktop for niri: glass, water, light and a lot of bubbles. Four quick choices, and everything here can be changed later in Settings.",
                        "A style sets the colours, glass, corners, fonts, motion and sounds at once.",
                        "The bar can float, sit against the edge, or frame the whole screen. niri doesn't need a dock: the launcher and the bar's taskbar do its job too.",
                        "Each of these is a switch in Settings later.",
                        "Some keys worth knowing. Mod is the Super (Windows) key."][win.page]
                }

                // ── the pages ──
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true

                    // the choices sit on a darker card
                    Rectangle {
                        visible: win.page > 0
                        anchors { fill: parent; leftMargin: -14; rightMargin: -14 }
                        radius: Theme.r(16)
                        color: Qt.rgba(0, 0.05, 0.18, 0.38)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                    }

                    // 0: welcome
                    GlossOrb { visible: win.page === 0; anchors.centerIn: parent; width: 120; height: 120; glyph: "󰖌"; glyphSize: 54; mouseArea.enabled: false }

                    // 1: style
                    Flow {
                        visible: win.page === 1
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 10
                        Repeater {
                            model: Style.list
                            Rectangle {
                                required property var modelData
                                readonly property bool on: Style.id === modelData.id
                                width: (parent.width - 20) / 3; height: 54; radius: Theme.r(16)
                                color: on ? Theme.alpha(Theme.accent, 0.45) : sMa.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.1)
                                border.width: on ? 2 : 1; border.color: Qt.rgba(1, 1, 1, on ? 0.9 : 0.4)
                                Row {
                                    anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                                    spacing: 10
                                    Rectangle { width: 20; height: 20; radius: Theme.r(10); color: parent.parent.modelData.accent || Theme.accent; border.width: 1; border.color: "white"; anchors.verticalCenter: parent.verticalCenter }
                                    Label { text: parent.parent.modelData.name; size: 14; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { id: sMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { Sound.play("toggle"); Style.apply(parent.modelData.id) } }
                            }
                        }
                    }

                    // 2: bar and dock
                    ColumnLayout {
                        visible: win.page === 2
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 16
                        SettingRow { Layout.fillWidth: true; label: "Bar"
                            Choice { options: [{ v: "floating", t: "Floating" }, { v: "full", t: "Attached" }, { v: "framed", t: "Framed" }]
                                     value: Config.data.bar.shape; onPicked: v => Config.setIn("bar", "shape", v) } }
                        SettingRow { Layout.fillWidth: true; label: "Where"
                            Choice { options: [{ v: "top", t: "Top" }, { v: "bottom", t: "Bottom" }]
                                     value: Config.data.bar.position; onPicked: v => Config.setIn("bar", "position", v) } }
                        SettingRow { Layout.fillWidth: true; label: "Dock"
                            AquaSwitch { checked: Config.data.dockEnabled; onToggled: Config.set("dockEnabled", !checked) } }
                    }

                    // 3: extras
                    ColumnLayout {
                        visible: win.page === 3
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 12
                        SettingRow { Layout.fillWidth: true; label: "Colours from the wallpaper"; description: "The accent and blues follow your wallpaper."
                            AquaSwitch { checked: Config.data.wallpaperColours; onToggled: Config.set("wallpaperColours", !checked) } }
                        SettingRow { Layout.fillWidth: true; label: "Sounds"; description: "Bubbles, chimes and clicks."
                            AquaSwitch { checked: Config.data.sounds; onToggled: Config.set("sounds", !checked) } }
                        SettingRow { id: petsRow; Layout.fillWidth: true; label: "Desktop pets"; description: "A jellyfish, a frog, a penguin, a cat and friends."
                            readonly property bool anyPet: ["jellyfish", "fish", "frog", "penguin", "cat", "butterfly", "robot", "climber"].some(k => Config.data.pets[k] === true)
                            AquaSwitch { checked: petsRow.anyPet
                                onToggled: { for (const k of ["jellyfish", "fish", "frog", "penguin", "cat", "butterfly", "robot", "climber"]) Config.setIn("pets", k, !checked) } } }
                        SettingRow { Layout.fillWidth: true; label: "Updates"; description: "Look for a new release once a day."
                            AquaSwitch { checked: Config.data.updateCheck; onToggled: Config.set("updateCheck", !checked) } }
                    }

                    // 4: keys
                    Grid {
                        visible: win.page === 4
                        anchors.centerIn: parent
                        columns: 2; columnSpacing: 26; rowSpacing: 10
                        Repeater {
                            model: [["Mod + Space", "Launcher: apps, = sums, : emoji, ; clipboard"], ["Mod + A", "Control centre"],
                                    ["Mod + I", "Settings"], ["Mod + Shift + G", "Gadget Studio"],
                                    ["Mod + Escape", "Lock the screen"], ["Mod + Return", "Terminal"]]
                            Label {
                                required property var modelData
                                required property int index
                                text: "<b>" + modelData[0] + "</b>   " + modelData[1]; textFormat: Text.StyledText; size: 14
                            }
                        }
                    }
                }

                // ── buttons ──
                RowLayout {
                    Layout.fillWidth: true
                    StudioButton { text: "Skip"; visible: win.page < win.pages - 1; onClicked: win.finish() }
                    Item { Layout.fillWidth: true }
                    StudioButton { glyph: "󰁍"; text: "Back"; visible: win.page > 0; onClicked: win.page-- }
                    StudioButton { glyph: win.page === win.pages - 1 ? "󰄬" : "󰁔"; text: win.page === win.pages - 1 ? "Start" : "Next"; primary: true
                        onClicked: { Sound.play("bubble", 0.5); if (win.page === win.pages - 1) win.finish(); else win.page++ } }
                }
            }
        }
    }
}
