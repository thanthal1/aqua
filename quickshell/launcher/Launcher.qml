import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The AQUA launcher. Opens out of the orb: the sheet scales up from the
// top-left with an overshoot while bubbles stream past behind it.
//   type      -> fuzzy app search (ranked by how often you launch things)
//   2+2*7     -> calculator   (Enter copies the result)
//   ?query    -> web search
//   >lock, >sleep, >reboot, >shutdown, >logout, >wallpaper, >settings
//   arrows/Tab move, Enter launches, Esc closes
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    visible: Ui.launcher || sheet.opacity > 0.01
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Quickshell.screens[0]

    WlrLayershell.namespace: "aqua-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.launcher && primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    BackgroundEffect.blurRegion: Region {
        x: sheet.x; y: sheet.y; width: sheet.width * sheet.scale; height: sheet.height * sheet.scale; radius: Theme.r(36)
    }

    property string query: ""
    property int sel: 0
    readonly property string mode: query.startsWith(">") ? "cmd" : query.startsWith("?") ? "web"
        : /^[0-9\s+\-*/().%^,]+$/.test(query) && /[0-9]/.test(query) && /[+\-*/%^]/.test(query) ? "calc" : "apps"
    readonly property var results: query.length && mode === "apps" ? Apps.search(query) : []
    readonly property var commands: [
        { name: "Lock", glyph: "󰌾", run: () => Session.lock() },
        { name: "Sleep", glyph: "󰒲", run: () => Session.suspend() },
        { name: "Log out", glyph: "󰍃", run: () => Session.logout() },
        { name: "Restart", glyph: "󰜉", run: () => Session.reboot() },
        { name: "Shut down", glyph: "󰐥", run: () => Session.poweroff() },
        { name: "Next wallpaper", glyph: "󰸉", run: () => Wallpapers.next() },
        { name: "Cycle time of day", glyph: "󰖨", run: () => Daylight.cyclePhase() },
        { name: "Control Center", glyph: "󰕮", run: () => { Ui.control = true } },
        { name: "Toggle gadgets", glyph: "󰖲", run: () => { Ui.gadgets = !Ui.gadgets } },
        { name: "Settings file", glyph: "󰒓", run: () => Quickshell.execDetached(["xdg-open", Config.dir + "/settings.json"]) }
    ]
    readonly property var cmdResults: mode === "cmd" ? commands.filter(c => c.name.toLowerCase().includes(query.slice(1).trim().toLowerCase())) : []
    readonly property string calc: {
        if (mode !== "calc") return ""
        try {
            const v = Function('"use strict"; return (' + query.replace(/\^/g, "**").replace(/,/g, "") + ')')()
            return (typeof v === "number" && isFinite(v)) ? String(Math.round(v * 1e10) / 1e10) : ""
        } catch (e) { return "" }
    }
    // the grid shown below the search field
    readonly property var gridModel: query.length ? results : Apps.all
    readonly property int cols: 6

    function close() { Ui.launcher = false }

    // the highlighted result, once typing pauses, is likely the one you'll
    // open: warm it (see Apps.warm)
    onSelChanged: warmSel.restart()
    onGridModelChanged: warmSel.restart()
    Timer {
        id: warmSel; interval: 350
        onTriggered: if (Ui.launcher && w.mode === "apps" && w.query.length) Apps.warm(w.gridModel[w.sel])
    }
    function activate(i) {
        if (mode === "calc") { if (calc) Quickshell.execDetached(["wl-copy", calc]); Sound.play("toggle"); close(); return }
        if (mode === "web") { Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(query.slice(1).trim())]); Sound.play("launch"); close(); return }
        if (mode === "cmd") { const c = cmdResults[i]; if (c) { close(); Sound.play("toggle"); c.run() } return }
        const e = gridModel[i]
        if (e) { Apps.launch(e); close() }
    }

    onVisibleChanged: if (visible) { query = ""; sel = 0; input.text = ""; input.forceActiveFocus() }
    Connections { target: Ui; function onLauncherChanged() { if (Ui.launcher) { input.forceActiveFocus(); Ui.control = false } } }

    // dim + aqua vignette behind the sheet; click to close
    Rectangle {
        anchors.fill: parent
        opacity: Ui.launcher ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.0, 0.25, 0.45, 0.35) }
            GradientStop { position: 1; color: Qt.rgba(0.0, 0.10, 0.20, 0.55) }
        }
        MouseArea { anchors.fill: parent; onClicked: w.close() }
    }

    // bubbles streaming up behind the sheet while it's open
    Repeater {
        model: Ui.launcher && Theme.animate ? 22 : 0
        Image {
            required property int index
            source: "../assets/bubble.svg"
            readonly property real sz: 14 + (index * 37 % 50)
            width: sz; height: sz
            sourceSize: Qt.size(sz * 2, sz * 2)
            x: (index * 173) % w.width
            opacity: 0.8
            NumberAnimation on y {
                from: w.height + 60; to: -80
                duration: 5000 + (index * 911) % 6000
                loops: Animation.Infinite
            }
        }
    }

    GlassPanel {
        id: sheet
        width: Math.min(900, w.width - 80)
        height: Math.min(680, w.height - 120)
        x: (w.width - width) / 2
        y: Math.max(70, (w.height - height) / 2 - 20)
        radius: Theme.r(36)
        transformOrigin: Item.TopLeft
        scale: Ui.launcher ? 1 : 0.15
        opacity: Ui.launcher ? 1 : 0
        Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on opacity { NumberAnimation { duration: Theme.normal } }
        tint: Qt.rgba(0.80, 0.95, 1.0, 0.24 - Theme.clarity * 0.1)
        tintBottom: Theme.alpha(Theme.ocean, 0.45)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 26
            spacing: 16

            // greeting
            RowLayout {
                Layout.fillWidth: true
                Column {
                    Layout.fillWidth: true
                    Label {
                        text: {
                            const h = new Date().getHours()
                            const name = UserInfo.first
                            return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening") + ", " + name
                        }
                        display: true; size: 28; font.weight: Font.Bold
                    }
                    Label {
                        text: Weather.ready ? Weather.description + ", " + Weather.temp + (Weather.location ? " in " + Weather.location : "") : "What would you like to do?"
                        size: 13; color: Theme.textDim
                    }
                }
                // power orbs
                Row {
                    spacing: 10
                    Repeater {
                        model: [
                            { g: "󰌾", c: Theme.accent, f: () => Session.lock(), t: "Lock" },
                            { g: "󰒲", c: Theme.sky, f: () => Session.suspend(), t: "Sleep" },
                            { g: "󰜉", c: Theme.mint, f: () => Session.reboot(), t: "Restart" },
                            { g: "󰐥", c: Theme.coral, f: () => Session.poweroff(), t: "Shut down" }
                        ]
                        GlossOrb {
                            required property var modelData
                            width: 40; height: 40
                            color: modelData.c; color2: Theme.mix(modelData.c, Theme.abyss, 0.5)
                            glyph: modelData.g; glyphSize: 17
                            onClicked: { w.close(); modelData.f() }
                        }
                    }
                }
            }

            // search capsule
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                radius: Theme.r(28)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.92) * Theme.glassGloss) }
                    GradientStop { position: 1; color: Qt.rgba(0.85, 0.96, 1, 0.85) }
                }
                border.width: 2
                border.color: input.activeFocus ? Theme.accent : Qt.rgba(1, 1, 1, 0.9)
                // focus glow
                RectangularShadow {
                    anchors.fill: parent
                    z: -1
                    radius: Theme.r(28); blur: 22; spread: 2
                    color: Theme.alpha(Theme.accent, input.activeFocus ? 0.7 : 0.0)
                    Behavior on color { ColorAnimation { duration: Theme.normal } }
                }
                Glyph {
                    id: mag
                    anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                    text: w.mode === "calc" ? "󰃬" : w.mode === "web" ? "󰖟" : w.mode === "cmd" ? "󰘳" : "󰍉"
                    size: 22; color: Theme.ocean; style: Text.Normal
                }
                TextInput {
                    id: input
                    anchors { left: mag.right; leftMargin: 14; right: calcOut.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    font.family: Theme.fontUi
                    font.pixelSize: 20
                    color: Theme.textDark
                    selectionColor: Theme.accent
                    clip: true
                    onTextChanged: { w.query = text; w.sel = 0 }
                    Text {
                        anchors.fill: parent
                        visible: !parent.text.length
                        text: "Search apps, type a sum, ?search the web, >commands"
                        font: parent.font
                        color: Theme.alpha(Theme.textDark, 0.4)
                    }
                    Keys.onPressed: e => {
                        const n = w.mode === "cmd" ? w.cmdResults.length : w.gridModel.length
                        const step = w.mode === "apps" ? 1 : 1
                        if (e.key === Qt.Key_Escape) { w.close(); e.accepted = true }
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { w.activate(w.sel); e.accepted = true }
                        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { w.sel = Math.min(n - 1, w.sel + 1); e.accepted = true }
                        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { w.sel = Math.max(0, w.sel - 1); e.accepted = true }
                        else if (e.key === Qt.Key_Down) { w.sel = Math.min(n - 1, w.sel + (w.mode === "apps" ? w.cols : 1)); e.accepted = true }
                        else if (e.key === Qt.Key_Up) { w.sel = Math.max(0, w.sel - (w.mode === "apps" ? w.cols : 1)); e.accepted = true }
                        if (e.accepted && e.key !== Qt.Key_Escape && e.key !== Qt.Key_Return) Sound.play("drop", 0.25)
                        grid.positionViewAtIndex(w.sel, GridView.Contain)
                    }
                }
                Label {
                    id: calcOut
                    anchors { right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
                    text: w.calc ? "= " + w.calc : ""
                    size: 22; display: true; font.weight: Font.Bold
                    color: Theme.ocean; style: Text.Normal
                }
            }

            // pinned + frequent strip (only when not searching)
            Row {
                Layout.fillWidth: true
                visible: !w.query.length
                spacing: 12
                Repeater {
                    model: Apps.pinned.concat(Apps.frequent.filter(f => !Apps.pinned.includes(f))).slice(0, 9)
                    GlossOrb {
                        required property var modelData
                        width: 62; height: 62
                        color: Theme.mix(Theme.accent, Theme.ice, 0.35)
                        color2: Theme.ocean
                        sound: ""
                        onClicked: { Apps.launch(modelData); w.close() }
                        Image {
                            anchors.centerIn: parent
                            width: 36; height: 36
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                            sourceSize: Qt.size(72, 72)
                        }
                    }
                }
            }

            Label {
                text: w.mode === "cmd" ? "Commands" : w.mode === "web" ? "Search the web" : w.mode === "calc" ? "Calculator — Enter copies the result"
                    : w.query.length ? (w.results.length ? "Best matches" : "Nothing found — try ?" + w.query + " to search the web") : "All applications"
                size: 13; font.weight: Font.DemiBold; color: Theme.textDim
            }

            // results
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: w.mode === "apps"
                clip: true
                cellWidth: width / w.cols
                cellHeight: 118
                model: w.gridModel
                currentIndex: w.sel
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: tile
                    required property var modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    readonly property bool current: index === w.sel
                    Rectangle {
                        id: tileBg
                        anchors.fill: parent; anchors.margins: 6
                        radius: Theme.r(22)
                        scale: tileMa.pressed ? 0.92 : (tileMa.containsMouse || tile.current) ? 1.04 : 1
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.25 } }
                        opacity: (tileMa.containsMouse || tile.current) ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.55) * Theme.glassGloss) }
                            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, (0.15) * Theme.glassGloss) }
                            GradientStop { position: 1; color: Theme.alpha(Theme.accent, 0.45) }
                        }
                        border.width: 1; border.color: "white"
                    }
                    Image {
                        id: ic
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 16
                        width: 52; height: 52
                        source: Quickshell.iconPath(tile.modelData.icon, "application-x-executable")
                        sourceSize: Qt.size(104, 104)
                        scale: (tileMa.containsMouse || tile.current) ? 1.12 : 1
                        Behavior on scale { SpringAnimation { spring: 4; damping: 0.2 } }
                    }
                    // reflection under the icon
                    Image {
                        anchors.horizontalCenter: ic.horizontalCenter
                        anchors.top: ic.bottom
                        width: 52; height: 18
                        source: ic.source
                        sourceSize: Qt.size(104, 104)
                        fillMode: Image.PreserveAspectCrop
                        verticalAlignment: Image.AlignBottom
                        transform: Scale { yScale: -1; origin.y: 9 }
                        opacity: 0.25
                    }
                    Label {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                        width: parent.width - 16
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.modelData.name
                        size: 12
                    }
                    MouseArea {
                        id: tileMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { w.sel = tile.index; w.activate(tile.index) }
                    }
                }
            }

            // command / web / calc list
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: w.mode !== "apps"
                spacing: 6
                clip: true
                model: w.mode === "cmd" ? w.cmdResults
                     : w.mode === "web" ? [{ name: "Search DuckDuckGo for “" + w.query.slice(1).trim() + "”", glyph: "󰖟" }]
                     : [{ name: w.calc ? w.query + "  =  " + w.calc : "Keep typing…", glyph: "󰃬" }]
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: ListView.view.width; height: 50; radius: Theme.r(25)
                    color: index === w.sel ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(1, 1, 1, 0.1)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, index === w.sel ? 0.9 : 0.3)
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 18; spacing: 14
                        Glyph { text: modelData.glyph; size: 20 }
                        Label { text: modelData.name; size: 15 }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { w.sel = index; w.activate(index) } }
                }
            }
        }
    }
}
