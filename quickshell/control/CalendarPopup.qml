import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// Drops from the clock capsule: month calendar with today as a glowing
// orb, a 3-day forecast, and world clocks.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Screens.popup
    visible: primary && (Ui.calendar || sheet.opacity > 0.01)
    WlrLayershell.namespace: "aqua-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    BackgroundEffect.blurRegion: Region { x: sheet.x; y: sheet.y; width: sheet.width; height: sheet.height; radius: Theme.r(30) }

    property date shown: new Date()
    readonly property date today: new Date()
    readonly property var cells: {
        const y = shown.getFullYear(), m = shown.getMonth()
        const first = new Date(y, m, 1)
        const start = (first.getDay() + 6) % 7    // Monday first
        const out = []
        for (let i = 0; i < 42; i++) out.push(new Date(y, m, 1 - start + i))
        return out
    }
    onVisibleChanged: if (visible) shown = new Date()

    MouseArea { anchors.fill: parent; onClicked: Ui.calendar = false }

    GlassPanel {
        id: sheet
        width: 700; height: 420
        x: (w.width - width) / 2
        // drops from the bar's clock, or rises to it when the bar is at the bottom
        readonly property real restY: Ui.barBottom ? w.height - height - Ui.barReach : Ui.barReach - 2
        y: Ui.calendar ? restY : restY + (Ui.barBottom ? 32 : -32)
        opacity: Ui.calendar ? 1 : 0
        Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        radius: Theme.r(30)
        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20

            ColumnLayout {
                Layout.preferredWidth: 320
                Layout.maximumWidth: 320
                Layout.fillHeight: true
                RowLayout {
                    Layout.preferredWidth: 320
                    GlossOrb { Layout.preferredWidth: 28; Layout.preferredHeight: 28; glyph: "󰅁"; glyphSize: 14; color: Theme.sky; halo: false
                        onClicked: w.shown = new Date(w.shown.getFullYear(), w.shown.getMonth() - 1, 1) }
                    Label { text: Qt.formatDate(w.shown, "MMMM yyyy"); display: true; size: 20; font.weight: Font.Bold
                        Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter }
                    GlossOrb { Layout.preferredWidth: 28; Layout.preferredHeight: 28; glyph: "󰅂"; glyphSize: 14; color: Theme.sky; halo: false
                        onClicked: w.shown = new Date(w.shown.getFullYear(), w.shown.getMonth() + 1, 1) }
                }
                Grid {
                    columns: 7
                    rowSpacing: 0; columnSpacing: 2
                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                        Label { required property var modelData; text: modelData; size: 11; color: Theme.textDim
                            width: 44; height: 24; horizontalAlignment: Text.AlignHCenter }
                    }
                    Repeater {
                        model: w.cells
                        Item {
                            required property var modelData
                            readonly property bool isToday: modelData.toDateString() === w.today.toDateString()
                            readonly property bool inMonth: modelData.getMonth() === w.shown.getMonth()
                            width: 44; height: 44
                            GlossOrb {
                                anchors.centerIn: parent
                                width: 36; height: 36
                                visible: parent.isToday
                                color: Theme.accent; sound: ""
                                SequentialAnimation on scale {
                                    // every day has an orb, and a hidden one still animates
                                    running: isToday && Ui.calendar && Theme.ambient; loops: Animation.Infinite
                                    NumberAnimation { to: 1.08; duration: 1400; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0; duration: 1400; easing.type: Easing.InOutSine }
                                }
                            }
                            Label {
                                anchors.centerIn: parent
                                text: parent.modelData.getDate()
                                size: 13
                                font.weight: parent.isToday ? Font.Bold : Font.Normal
                                opacity: parent.inMonth ? 1 : 0.35
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }

            Rectangle { Layout.fillHeight: true; width: 1; color: Qt.rgba(1, 1, 1, 0.35) }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10
                Label { text: Weather.location || "Weather"; size: 14; font.weight: Font.Bold }
                Repeater {
                    model: Weather.forecast.slice(0, 3)
                    RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Label { text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date), "dddd"); size: 13; Layout.fillWidth: true }
                        Glyph { text: ({ sun: "󰖙", partly: "󰖕", cloud: "󰖐", rain: "󰖗", storm: "󰖓", snow: "󰖘" })[Weather.classify(modelData.code)]; size: 18 }
                        Label { text: Weather.fmt(modelData.maxC) + " / " + Weather.fmt(modelData.minC); size: 13; Layout.preferredWidth: 70; horizontalAlignment: Text.AlignRight }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(1, 1, 1, 0.35) }
                Label { text: "World clocks"; size: 14; font.weight: Font.Bold }
                Repeater {
                    model: Config.data.worldClocks
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Label { text: modelData.name; size: 13; Layout.fillWidth: true }
                        Label {
                            size: 13; font.weight: Font.DemiBold
                            text: WorldTime.format(modelData.tz, clock.date)
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
