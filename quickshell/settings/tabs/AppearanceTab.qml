import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core
import qs.services
import qs.components
import qs.settings

ColumnLayout {
    id: page
    spacing: 18
    readonly property int wallpaperRows: 6      // two rows of three before "Show all"
    property bool showAllWallpapers: false
    property string wallTarget: ""     // "" = every screen; else one output's own wallpaper
    SettingsSection {
        title: "Style"
        SettingRow { key: "style"; label: "Style"; description: "One choice sets colours, glass, corners, fonts, motion, the wallpaper's particles and sounds. Each style remembers the accent you pick while you're in it."; stacked: true
            ColumnLayout {
                Flow {
                    Layout.preferredWidth: 600
                    spacing: 10
                    Repeater {
                        model: Style.list
                        Item {
                            id: sc
                            required property var modelData
                            readonly property bool on: Style.id === modelData.id
                            readonly property var sw: modelData.swatch || []
                            width: 156; height: 122
                            Rectangle {
                                id: sframe
                                width: 156; height: 96; radius: Theme.r(16)
                                border.width: sc.on ? 3 : 1
                                border.color: sc.on ? Theme.lime : Qt.rgba(1, 1, 1, sma.containsMouse ? 0.8 : 0.4)
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: sc.sw[2] || "#00BFEA" }
                                    GradientStop { position: 0.55; color: sc.sw[1] || "#007ACD" }
                                    GradientStop { position: 1.0; color: sc.sw[0] || "#04263F" }
                                }
                                // a little pane of the style's glass, lit by its accent
                                Rectangle {
                                    x: 18; y: 20; width: 86; height: 44; radius: Theme.r(10)
                                    color: Qt.rgba(1, 1, 1, 0.18)
                                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
                                    Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 } height: 18; radius: Theme.r(8); color: Qt.rgba(1, 1, 1, 0.35) }
                                }
                                Rectangle { x: 116; y: 26; width: 22; height: 22; radius: Theme.r(11); color: sc.modelData.accent || Theme.accent; border.width: 1; border.color: "white" }
                                Rectangle { x: 116; y: 54; width: 22; height: 22; radius: Theme.r(11); color: sc.sw[3] || Theme.lime; border.width: 1; border.color: "white" }
                            }
                            Text {
                                anchors { top: sframe.bottom; topMargin: 6; horizontalCenter: sframe.horizontalCenter }
                                text: sc.modelData.name
                                color: Theme.text; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: sc.on ? Font.DemiBold : Font.Normal
                            }
                            MouseArea {
                                id: sma
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: if (!sc.on && Style.apply(sc.modelData.id)) Sound.play("swoosh")
                            }
                        }
                    }
                }
            }
        }
        SettingRow { key: "styleWallpaper"; label: "Change the wallpaper with the style"; description: "Off: your wallpaper stays when you switch. On: each style brings its own, or the one you last used with it; off again gives you yours back."
            AquaSwitch { checked: Config.data.styleWallpaper; onToggled: Wallpapers.setFollowStyle(!checked) } }
    }
    SettingsSection {
        title: "Colour & glass"
        SettingRow { key: "wallpaperColours"; label: "Colours from the wallpaper"
            description: Config.data.wallpaperColours
                ? (Theme.wall ? "The accent and the blues follow the wallpaper on the main screen. Greens stay green." : "This wallpaper is too grey to take a colour from: the style's own colours stay.")
                : "Takes the accent from the wallpaper and turns the style's blues to match. Apps on the default palette of the Aqua look follow too."
            AquaSwitch { checked: Config.data.wallpaperColours; onToggled: Config.set("wallpaperColours", !checked) } }
        SettingRow { key: "accent"; label: "Accent colour"; stacked: true; visible: !Theme.wall
            Swatches { value: Config.data.accent; onPicked: c => Config.set("accent", c) } }
        SettingRow { key: "transparency"; label: "Glass clarity"; description: "Frosted (left) to crystal clear (right)."
            ValueSlider { width: 300; value: Config.data.transparency; onMoved: v => Config.set("transparency", v) } }
        SettingRow { key: "motion"; label: "Animation"; description: "0% is still; 200% is maximal."
            ValueSlider { width: 300; to: 2; value: Config.data.animationIntensity; fill: Theme.mint; onMoved: v => Config.set("animationIntensity", v) } }
    }
    SettingsSection {
        title: "Wallpaper"
        SettingRow { key: "wallpaper"; label: "Wallpaper"; description: "Pick one, rotate them all, or add any image, GIF or video. AQUA's own follow the sun with dawn, day, dusk and night versions; an image you add gets those too, made in the background. GIFs and videos play silently on a loop, and pause when the screen is locked or in Eco."; stacked: true
            ColumnLayout {
                spacing: 8
                // more than one screen: pick for all of them, or for one
                Choice {
                    visible: Screens.many
                    options: [{ v: "", t: "All screens" }].concat(Screens.list.map(x => ({ v: x.name, t: x.name })))
                    value: page.wallTarget; onPicked: v => page.wallTarget = v
                }
                Flow {
                    Layout.preferredWidth: 600
                    spacing: 10
                    // the collection, then the wallpaper folder's images: two
                    // rows unless "Show all" is on (the selected one always shows)
                    Repeater {
                        model: {
                            const all = Wallpapers.all
                            if (page.showAllWallpapers || all.length <= page.wallpaperRows) return all
                            const some = all.slice(0, page.wallpaperRows)
                            const cur = Wallpapers.current
                            if (cur && !some.includes(cur)) some[some.length - 1] = cur
                            return some
                        }
                        Item {
                            id: card
                            required property string modelData
                            readonly property bool on: page.wallTarget
                                ? Wallpapers.entryFor(page.wallTarget) === modelData
                                : Config.data.wallpaper === modelData || (Config.data.wallpaper !== "auto" && Wallpapers.current === modelData)
                            readonly property bool fromFolder: modelData.startsWith("/")
                            readonly property bool making: Wallpapers.grading === modelData || Wallpapers.gradeQueue.includes(modelData)
                            width: 156; height: 116
                            Rectangle {
                                id: frame
                                width: 156; height: 96; radius: Theme.r(16)
                                color: Qt.rgba(1, 1, 1, 0.15)
                                border.width: card.on ? 3 : 1
                                border.color: card.on ? Theme.lime : Qt.rgba(1, 1, 1, cardMa.containsMouse ? 0.8 : 0.4)
                                ClippingRectangle {
                                    anchors.fill: parent; anchors.margins: card.on ? 3 : 1
                                    radius: frame.radius - anchors.margins
                                    color: "transparent"
                                    Image {
                                        id: thumbImg
                                        anchors.fill: parent
                                        source: Wallpapers.thumb(card.modelData)
                                        sourceSize: Qt.size(320, 200)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        opacity: status === Image.Ready ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: 250 } }
                                    }
                                    // it moves: say so
                                    Rectangle {
                                        readonly property string k: Wallpapers.entryKind(card.modelData)
                                        visible: k !== "still"
                                        anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
                                        width: badge.implicitWidth + 12; height: 20; radius: Theme.r(10)
                                        color: Qt.rgba(0, 0, 0, 0.55)
                                        Text {
                                            id: badge
                                            anchors.centerIn: parent
                                            text: parent.k === "animated" ? "GIF" : "󰐊 " + (parent.k === "video" ? "Video" : "Moving")
                                            color: "white"; font.pixelSize: 10; font.bold: true
                                        }
                                    }
                                    // until its thumbnail is made: a soft glass shimmer
                                    Rectangle {
                                        id: shim
                                        anchors.fill: parent
                                        visible: thumbImg.status !== Image.Ready
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.06) * Theme.glassGloss) }
                                            GradientStop { position: shim.shimmerPos; color: Qt.rgba(1, 1, 1, (0.22) * Theme.glassGloss) }
                                            GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.06) * Theme.glassGloss) }
                                        }
                                        property real shimmerPos: 0.5
                                        SequentialAnimation on shimmerPos {
                                            running: thumbImg.status !== Image.Ready && Theme.lazy > 0; loops: Animation.Infinite
                                            NumberAnimation { from: 0.05; to: 0.95; duration: 1100; easing.type: Easing.InOutSine }
                                            NumberAnimation { from: 0.95; to: 0.05; duration: 1100; easing.type: Easing.InOutSine }
                                        }
                                    }
                                    // while its time-of-day versions are being made
                                    Rectangle {
                                        visible: card.making
                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                        height: 26; color: Qt.rgba(0.02, 0.15, 0.3, 0.7)
                                        Row {
                                            anchors.centerIn: parent; spacing: 6
                                            Glyph { text: "󰔟"; size: 12
                                                RotationAnimation on rotation { running: card.making; loops: Animation.Infinite; from: 0; to: 360; duration: 1600 } }
                                            Label { text: "making dawn & night…"; size: 10 }
                                        }
                                    }
                                }
                                MouseArea { id: cardMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Sound.play("toggle")
                                        if (page.wallTarget) Screens.setPref(page.wallTarget, "wallpaper", card.modelData === Wallpapers.current ? "" : card.modelData)
                                        else Config.set("wallpaper", card.modelData)
                                    } }
                                GlossOrb {
                                    visible: !card.fromFolder && card.modelData !== Wallpapers.defaultName && (cardMa.containsMouse || hovered)
                                    anchors { top: parent.top; right: parent.right; margins: 6 }
                                    width: 22; height: 22; halo: false
                                    glyph: "󰅖"; glyphSize: 11; color: Theme.coral; color2: "#B03A30"
                                    onClicked: Wallpapers.remove(card.modelData)
                                }
                            }
                            Label { y: 99; width: parent.width; elide: Text.ElideMiddle; size: 11
                                text: Wallpapers.label(card.modelData) + (card.modelData === Wallpapers.defaultName ? " (default)" : "")
                                color: card.on ? Theme.text : Theme.textDim }
                        }
                    }
                    // rotate everything
                    Item {
                        width: 156; height: 116
                        visible: Wallpapers.all.length > 1
                        readonly property bool on: Config.data.wallpaper === "auto"
                        Rectangle {
                            width: 156; height: 96; radius: Theme.r(16)
                            color: rotMa.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.12)
                            border.width: parent.on ? 3 : 1
                            border.color: parent.on ? Theme.lime : Qt.rgba(1, 1, 1, 0.4)
                            Glyph { anchors.centerIn: parent; text: "󰑓"; size: 30 }
                            MouseArea { id: rotMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("toggle"); Config.set("wallpaper", "auto") } }
                        }
                        Label { y: 99; text: "Rotate all"; size: 11; color: Theme.textDim }
                    }
                    // add any image
                    Item {
                        width: 156; height: 116
                        Rectangle {
                            width: 156; height: 96; radius: Theme.r(16)
                            color: addMa.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.08)
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
                            Glyph { anchors.centerIn: parent; text: Wallpapers.adding ? "󰔟" : "󰐕"; size: 30
                                RotationAnimation on rotation { running: Wallpapers.adding; loops: Animation.Infinite; from: 0; to: 360; duration: 1600 } }
                            MouseArea { id: addMa; anchors.fill: parent; hoverEnabled: true; enabled: !Wallpapers.adding
                                onContainsMouseChanged: if (containsMouse) Wallpapers.warmPicker()
                                cursorShape: Qt.PointingHandCursor; onClicked: Wallpapers.add() }
                        }
                        Label { y: 99; text: Wallpapers.adding ? "Adding…" : "Add an image…"; size: 11; color: Theme.textDim }
                    }
                    // more than two rows: show them all, or fold them away again
                    Item {
                        width: 156; height: 116
                        visible: Wallpapers.all.length > page.wallpaperRows
                        Rectangle {
                            width: 156; height: 96; radius: Theme.r(16)
                            color: moreMa.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.08)
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
                            Column {
                                anchors.centerIn: parent; spacing: 2
                                Glyph { anchors.horizontalCenter: parent.horizontalCenter; size: 26
                                        text: page.showAllWallpapers ? "󰅃" : "󰅀" }
                                Label { anchors.horizontalCenter: parent.horizontalCenter; size: 11
                                        text: page.showAllWallpapers ? "fewer" : "+" + (Wallpapers.all.length - page.wallpaperRows) + " more" }
                            }
                            MouseArea { id: moreMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("toggle"); page.showAllWallpapers = !page.showAllWallpapers } }
                        }
                        Label { y: 99; size: 11; color: Theme.textDim
                                text: page.showAllWallpapers ? "Show fewer" : "Show all " + Wallpapers.all.length }
                    }
                }
                Label { visible: Wallpapers.addError !== ""; text: Wallpapers.addError; size: 12; color: Theme.coral
                        wrapMode: Text.Wrap; Layout.preferredWidth: 600 }
            }
        }
        SettingRow { key: "wallpaperLayout"; label: "Fit, framing and water"; stacked: true
            description: Wallpapers.current
                ? "How " + (Config.data.wallpaper === "auto" ? "the wallpaper showing now (" + Wallpapers.label(Wallpapers.current) + ")" : "this wallpaper") + " sits on the screen. In Fill, drag the picture to choose what stays in view and scroll to zoom. Each wallpaper keeps its own."
                : "Pick a wallpaper first."
            ColumnLayout {
                id: framing
                spacing: 10
                enabled: Wallpapers.current !== ""
                // what you're editing: applied to the screen a moment after you stop
                property string entry: Wallpapers.current
                property var edit: Wallpapers.layoutOf(entry)
                onEntryChanged: { edit = Wallpapers.layoutOf(entry); takeWater() }
                // where its water starts (Wallpapers.waterOf): your own choice,
                // or null for whatever the wallpaper says (no water, if it doesn't)
                property var water: null
                readonly property var says: typeof Wallpapers.meta.waterline === "number" ? Wallpapers.meta.waterline : null
                readonly property real sea: water !== null ? water : says !== null ? says : -1
                readonly property bool lined: sea > 0
                function takeWater() { const v = (Config.data.wallpaperWater || {})[entry]; water = typeof v === "number" ? v : null }
                Component.onCompleted: takeWater()
                function setSea(v) { water = v !== null && v < 0 && says === null ? null : v; pour.restart() }
                Timer { id: pour; interval: 250; onTriggered: Wallpapers.setWater(framing.entry, framing.water) }
                function change(k, v) {
                    const e = Object.assign({}, edit); e[k] = v; edit = e
                    commit.restart()
                }
                Timer { id: commit; interval: 350; onTriggered: Wallpapers.setLayout(framing.entry, framing.edit) }
                Connections {      // edited elsewhere (or reset): follow
                    target: Config.data
                    function onWallpaperWaterChanged() { if (!pour.running && !lineMa.pressed) framing.takeWater() }
                    function onWallpaperLayoutsChanged() { if (!commit.running && !pan.active) framing.edit = Wallpapers.layoutOf(framing.entry) }
                }
                readonly property var scr: Quickshell.screens.length ? Quickshell.screens[0] : null
                readonly property real sw: scr ? scr.width : 1920
                readonly property real sh: scr ? scr.height : 1080

                Row {
                    spacing: 6
                    Repeater {
                        model: [
                            { id: "fill", g: "󰩨", t: "Fill" }, { id: "fit", g: "󰁌", t: "Fit" },
                            { id: "stretch", g: "󰘖", t: "Stretch" }, { id: "center", g: "󰘞", t: "Center" },
                            { id: "tile", g: "󰕰", t: "Tile" }
                        ]
                        StudioButton {
                            required property var modelData
                            glyph: modelData.g; text: modelData.t
                            primary: framing.edit.fit === modelData.id
                            onClicked: framing.change("fit", modelData.id)
                        }
                    }
                }
                // the screen, shrunk: the same component the desktop draws with
                Rectangle {
                    id: box
                    width: 520; height: Math.round(width * framing.sh / framing.sw)
                    radius: Theme.r(12)
                    color: "black"
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.55)
                    clip: true
                    readonly property real k: width / framing.sw
                    WallpaperImage {
                        id: shot
                        width: framing.sw; height: framing.sh
                        scale: box.k; transformOrigin: Item.TopLeft
                        source: Wallpapers.image(Daylight.shownPhase)
                        kind: Wallpapers.kindOf(source)
                        playing: page.visible
                        layout: framing.edit
                        decodeMax: 1800
                    }
                    // drag moves the picture: x/y say where it sits in the room it has
                    DragHandler {
                        id: pan
                        target: null
                        enabled: !lineMa.containsMouse && !lineMa.pressed && framing.edit.fit !== "stretch" && framing.edit.fit !== "tile"
                        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        property var from: null
                        onActiveChanged: if (active) from = { x: framing.edit.x, y: framing.edit.y }
                        onTranslationChanged: {
                            if (!active || !from) return
                            const sx = (framing.sw - shot.natural.width * shot.scaleTo) * box.k
                            const sy = (framing.sh - shot.natural.height * shot.scaleTo) * box.k
                            const e = Object.assign({}, framing.edit)
                            if (Math.abs(sx) > 1) e.x = Math.max(0, Math.min(1, from.x + translation.x / sx))
                            if (Math.abs(sy) > 1) e.y = Math.max(0, Math.min(1, from.y + translation.y / sy))
                            framing.edit = e
                            commit.restart()
                        }
                    }
                    WheelHandler {
                        enabled: framing.edit.fit !== "stretch" && framing.edit.fit !== "tile"
                        onWheel: ev => framing.change("zoom", Math.max(1, Math.min(4, framing.edit.zoom * (ev.angleDelta.y > 0 ? 1.08 : 1 / 1.08))))
                    }
                    // the water: a tint over it, and its surface to drag
                    Item {
                        id: tide
                        anchors.fill: parent
                        visible: shot.ready && framing.sea >= 0
                        readonly property real at: framing.lined ? (shot.pic.y + framing.sea * shot.pic.height) * box.k : 0
                        readonly property real y0: Math.max(0, Math.min(box.height, at))
                        Rectangle {
                            y: tide.y0; width: parent.width; height: parent.height - y
                            gradient: Gradient {
                                GradientStop { position: 0; color: Qt.rgba(0.3, 0.85, 1, 0.38) }
                                GradientStop { position: 1; color: Qt.rgba(0, 0.45, 0.9, 0.22) }
                            }
                        }
                        Item {
                            visible: framing.lined
                            y: Math.max(12, Math.min(box.height - 12, tide.at)) - height / 2
                            width: parent.width; height: 24
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: lineMa.containsMouse || lineMa.pressed ? 3 : 2; color: "white" }
                            Rectangle {
                                anchors.centerIn: parent
                                width: grip.implicitWidth + 20; height: 22; radius: Theme.r(11)
                                color: Theme.accent; border.width: 1; border.color: "white"
                                Text { id: grip; anchors.centerIn: parent; text: "Water starts here"; color: Theme.onAccent; font.pixelSize: 11; font.bold: true }
                            }
                            MouseArea {
                                id: lineMa
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: Qt.SizeVerCursor
                                onPositionChanged: m => {
                                    if (!pressed || shot.pic.height < 1) return
                                    const y = Math.max(0, Math.min(box.height, mapToItem(box, m.x, m.y).y)) / box.k
                                    framing.setSea(Math.max(0.01, Math.min(0.99, (y - shot.pic.y) / shot.pic.height)))
                                }
                            }
                        }
                    }
                    // thirds, while you drag
                    Repeater {
                        model: 4
                        Rectangle {
                            required property int index
                            readonly property bool across: index < 2
                            x: across ? 0 : box.width * (index - 1) / 3
                            y: across ? box.height * (index + 1) / 3 : 0
                            width: across ? box.width : 1; height: across ? 1 : box.height
                            color: Qt.rgba(1, 1, 1, 0.5)
                            opacity: pan.active ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                        }
                    }
                    Rectangle {
                        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                        visible: framing.edit.fit !== "stretch" && framing.edit.fit !== "tile"
                        width: hint.implicitWidth + 16; height: 24; radius: Theme.r(12)
                        color: Qt.rgba(0, 0, 0, 0.45)
                        Text { id: hint; anchors.centerIn: parent; text: "Drag to move · scroll to zoom"; color: "white"; font.pixelSize: 11 }
                    }
                }
                RowLayout {
                    spacing: 8
                    ValueSlider {
                        width: 300; from: 1; to: 4; step: 0.05; glyph: "󰍉"
                        enabled: framing.edit.fit !== "stretch" && framing.edit.fit !== "tile"
                        value: framing.edit.zoom; fill: Theme.sky
                        format: v => Math.round(v * 100) + "%"
                        onMoved: v => framing.change("zoom", v)
                    }
                    StudioButton {
                        text: "Centre"; glyph: "󰘞"
                        onClicked: { const e = Object.assign({}, framing.edit); e.x = 0.5; e.y = 0.5; framing.edit = e; commit.restart() }
                    }
                    StudioButton {
                        text: "Reset"; glyph: "󰑓"
                        onClicked: { framing.edit = { fit: "fill", x: 0.5, y: 0.5, zoom: 1 }; commit.restart() }
                    }
                }
                Row {
                    spacing: 6
                    StudioButton { glyph: "󰖭"; text: "No water"; primary: framing.sea < 0; onClicked: framing.setSea(-1) }
                    StudioButton { glyph: "󰖌"; text: "Water line"; primary: framing.lined
                        onClicked: if (!framing.lined) framing.setSea(framing.says > 0 ? framing.says : 0.6) }
                    StudioButton { glyph: "󰈺"; text: "All underwater"; primary: framing.sea === 0; onClicked: framing.setSea(0) }
                    // only for a wallpaper that knows its water, once you've changed it
                    StudioButton { glyph: "󰑓"; text: "Reset water"; visible: framing.says !== null && framing.water !== null; onClicked: framing.setSea(null) }
                }
                // the same as a number: how much of the picture is water
                RowLayout {
                    spacing: 8
                    Label { text: "Water level"; size: 12 }
                    ValueSlider {
                        width: 300; from: 0; to: 1; step: 0.01; glyph: "󰖌"
                        value: framing.sea < 0 ? 0 : 1 - framing.sea; fill: Theme.sky
                        format: v => framing.sea < 0 ? "None" : Math.round(v * 100) + "%"
                        onMoved: v => framing.setSea(v < 0.005 ? -1 : v > 0.995 ? 0 : 1 - v)
                    }
                }
                Label {
                    size: 12; color: Theme.textDim
                    Layout.preferredWidth: 520; wrapMode: Text.Wrap
                    readonly property real y0: tide.at / box.height
                    text: framing.sea < 0 ? "No fish or jellyfish on this wallpaper. If the picture has water, choose Water line and drag it to the surface."
                        : framing.sea === 0 ? "The fish use the whole screen."
                        : !Wallpapers.deepEnough(y0, framing.sh) ? "Too little water in view for fish. Drag the line up if there's more."
                        : "Drag the line to the water's surface. Fish, light and bubbles stay below it."
                }
            }
        }
        SettingRow { key: "wallpaperFolder"; label: "Wallpaper folder"
            description: Config.data.wallpaperFolder
                ? Config.data.wallpaperFolder + "  ·  " + Wallpapers.folderImages.length + " image" + (Wallpapers.folderImages.length === 1 ? "" : "s") + ", used as they are"
                : "Point at a folder of images and they all join the choices above (and Rotate all)."
            RowLayout {
                spacing: 6
                StudioButton { glyph: "󰉋"; text: Config.data.wallpaperFolder ? "Change…" : "Choose…"; onClicked: Wallpapers.chooseFolder()
                    HoverHandler { onHoveredChanged: if (hovered) Wallpapers.warmPicker() } }
                StudioButton { visible: Config.data.wallpaperFolder !== ""; text: "Clear"; onClicked: Wallpapers.clearFolder() }
            }
        }
        SettingRow { key: "rotate"; label: "Change wallpaper every"
            ValueSlider { width: 300; from: 0.5; to: 12; step: 0.5; value: Config.data.rotateHours; fill: Theme.lime
                format: v => v < 1 ? Math.round(v * 60) + " min" : v + " h"; onMoved: v => Config.set("rotateHours", v) } }
        SettingRow { key: "weatherReactive"; label: "Wallpaper follows the weather"; description: "Rain on the glass when it rains, snow when it snows."
            AquaSwitch { checked: Config.data.weatherReactive; onToggled: Config.set("weatherReactive", !checked) } }
        SettingRow { key: "wallpaperDaylight"; label: "Change with the time of day"
            description: "AQUA's wallpapers have dawn, day, golden hour, dusk and night versions that follow the sun. Off: always the daytime one."
            AquaSwitch { checked: Config.data.wallpaperDaylight; onToggled: Config.set("wallpaperDaylight", !checked) } }
        SettingRow { key: "phase"; label: "Time of day"; visible: Config.data.wallpaperDaylight; description: "The light follows the real sun. Preview another time (middle-click the desktop does the same)."
            RowLayout {
                spacing: 6
                Label { text: Daylight.shownPhase + (Daylight.phaseOverride ? " (preview)" : ""); size: 12; Layout.preferredWidth: 110 }
                StudioButton { glyph: "󰖨"; text: "Next"; onClicked: Daylight.cyclePhase() }
                StudioButton { visible: Daylight.phaseOverride !== ""; text: "Follow the sun"; onClicked: Daylight.phaseOverride = "" }
            }
        }
    }
}
