import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The dock: a floating glass shelf. Icons stand on it and are mirrored in
// its surface; hovering magnifies them along a smooth curve, launching makes
// the icon bounce until its window shows up, running apps get a glowing
// bead underneath.
PanelWindow {
    id: dock
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "aqua-dock"
    WlrLayershell.layer: WlrLayer.Top
    anchors { bottom: true; left: true; right: true }
    // tall enough for a magnified, bouncing icon's name bubble; only the
    // icons take input (hitArea), the rest is see-through headroom
    implicitHeight: 184
    exclusiveZone: autoHide ? 0 : 82
    color: "transparent"

    // auto-hide (settings.dockAutoHide): it sinks below the screen edge and
    // a 3px strip there brings it back; it stays a moment after you leave
    readonly property bool autoHide: Config.data.dockAutoHide
    readonly property bool shown: !autoHide || hover.hovered || holdOpen.running
    Timer { id: holdOpen; interval: 700 }
    readonly property real sink: shown ? 0 : 130

    mask: Region { item: hitArea }
    Binding { target: Ui; property: "dockSpan"; value: shelf.width; when: Quickshell.screens.length < 2 || dock.modelData === Screens.main }
    BackgroundEffect.blurRegion: Region {
        x: shelf.x; y: shelf.y; width: shelf.width; height: shelf.height; radius: Theme.r(22)
    }

    // pinned first, then anything running that isn't pinned
    readonly property var windows: Niri.windows.values
    readonly property var items: {
        Apps.all.length   // re-evaluate once desktop entries are loaded
        const out = []
        const seen = {}
        for (const e of Apps.pinned) {
            const id = e.id
            out.push({ entry: e, appId: id, pinned: true })
            seen[id.toLowerCase()] = true
        }
        for (const win of windows) {
            const id = (win.appId || "").toLowerCase()
            if (!id || seen[id]) continue
            const e = AppIcons.entry(win.appId)
            if (e && seen[e.id.toLowerCase()]) continue
            seen[id] = true
            out.push({ entry: e, appId: win.appId, pinned: false })
        }
        return out
    }
    function windowsFor(it) {
        const ids = [it.appId.toLowerCase()]
        if (it.entry) ids.push(it.entry.id.toLowerCase(), (it.entry.startupClass || "").toLowerCase())
        return windows.filter(w => {
            const a = (w.appId || "").toLowerCase()
            if (!a) return false
            if (ids.includes(a)) return true
            const e = AppIcons.entry(w.appId)
            return e && it.entry && e.id === it.entry.id
        })
    }

    property real mouseX: -1000
    readonly property int iconSize: 54
    readonly property int slot: 66

    Item {
        id: hitArea
        x: dock.shown ? shelf.x - 10 : 0
        width: dock.shown ? shelf.width + 20 : dock.width
        // up to the icons' tops, and higher once they've grown under the
        // pointer: what's just above the dock is the desktop's (and the pets')
        height: !dock.shown ? 3 : hover.hovered ? 120 : 86
        y: dock.height - height
    }

    // the shelf: a glass slab with a bright front lip
    GlassPanel {
        id: shelf
        width: row.width + 36
        height: 58
        x: (dock.width - width) / 2
        y: dock.height - height - 10 + dock.sink
        Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        radius: Theme.r(22)
        glossStrength: 0.7
        tint: Qt.rgba(0.85, 0.97, 1.0, 0.26 - Theme.clarity * 0.12)
        Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        // front lip highlight
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            anchors.bottomMargin: 5
            height: 2; radius: Theme.r(1)
            color: Qt.rgba(1, 1, 1, 0.75)
        }
    }

    Row {
        id: row
        anchors.horizontalCenter: shelf.horizontalCenter
        y: shelf.y - dock.iconSize * 0.55
        spacing: 0
        Behavior on width { NumberAnimation { duration: Theme.normal } }

        Repeater {
            model: dock.items
            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property var wins: dock.windowsFor(modelData)
                readonly property bool running: wins.length > 0
                readonly property bool focused: wins.some(w => w.focused)
                // distance from the cursor to this icon's *resting* slot, so
                // magnification can't feed back into its own layout
                readonly property real restCenter: (dock.width - dock.items.length * dock.slot) / 2 + (index + 0.5) * dock.slot
                readonly property real dist: Math.abs(dock.mouseX - restCenter)
                readonly property real mag: Theme.animate ? 1 + 0.55 * Math.exp(-Math.pow(dist / 90, 2)) : 1
                property real bounce: 0

                width: dock.slot * (0.85 + 0.15 * mag)
                height: dock.iconSize * 2

                Image {
                    id: icon
                    readonly property real s: dock.iconSize * cell.mag
                    width: s; height: s
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dock.iconSize * 1.25 - s - cell.bounce
                    source: Quickshell.iconPath(cell.modelData.entry ? cell.modelData.entry.icon : AppIcons.icon(cell.modelData.appId), "application-x-executable")
                    sourceSize: Qt.size(128, 128)
                    smooth: true
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Qt.rgba(0, 0.15, 0.3, 0.55)
                        shadowVerticalOffset: 4
                        shadowBlur: 0.5
                        brightness: ma.containsMouse ? 0.08 : 0
                    }
                }
                // mirror on the shelf surface
                Image {
                    width: icon.width; height: icon.height * 0.5
                    anchors.horizontalCenter: icon.horizontalCenter
                    y: dock.iconSize * 1.25 + 2 + cell.bounce * 0.4
                    source: icon.source
                    sourceSize: Qt.size(128, 128)
                    fillMode: Image.PreserveAspectCrop
                    verticalAlignment: Image.AlignBottom
                    transform: Scale { yScale: -1; origin.y: height / 2 }
                    opacity: 0.28 - cell.bounce / 200
                }
                // running bead: seated on the shelf, just above its front lip
                // (it used to hang below the shelf and off the screen edge)
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: shelf.y + shelf.height - 19 - row.y
                    width: cell.focused ? 18 : 7; height: 7; radius: Theme.r(3.5)
                    visible: cell.running
                    Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
                    gradient: Gradient {
                        GradientStop { position: 0; color: "white" }
                        GradientStop { position: 1; color: cell.focused ? Theme.lime : Theme.accent }
                    }
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.accent; shadowBlur: 0.8; shadowVerticalOffset: 0 }
                }
                // name bubble
                Rectangle {
                    visible: ma.containsMouse
                    anchors.horizontalCenter: icon.horizontalCenter
                    y: icon.y - 34
                    width: nl.implicitWidth + 20; height: 26; radius: Theme.r(13)
                    color: Theme.alpha(Theme.abyss, 0.78)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.6)
                    Label { id: nl; anchors.centerIn: parent; size: 12
                        text: cell.modelData.entry ? cell.modelData.entry.name : cell.modelData.appId }
                }

                SequentialAnimation {
                    id: hop
                    loops: 3
                    NumberAnimation { target: cell; property: "bounce"; to: 26; duration: 230; easing.type: Easing.OutQuad }
                    NumberAnimation { target: cell; property: "bounce"; to: 0; duration: 330; easing.type: Easing.OutBounce }
                }
                onRunningChanged: if (running) hop.loops = 1

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    // resting on an icon for a moment = probably about to open it
                    onContainsMouseChanged: if (containsMouse) warmSoon.restart(); else warmSoon.stop()
                    Timer { id: warmSoon; interval: 150; onTriggered: if (!cell.running) Apps.warm(cell.modelData.entry) }
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: m => {
                        const it = cell.modelData
                        if (m.button === Qt.MiddleButton || (!cell.running && m.button === Qt.LeftButton)) {
                            if (it.entry) { hop.loops = 3; hop.restart(); Apps.launch(it.entry) }
                        } else if (m.button === Qt.LeftButton) {
                            // cycle through this app's windows
                            const ws = cell.wins
                            const fi = ws.findIndex(w => w.focused)
                            const target = ws[(fi + 1) % ws.length]
                            Niri.dispatch(["focus-window", "--id", target.id.toString()])
                            Sound.play("bubble", 0.5)
                        } else if (m.button === Qt.RightButton) {
                            // right click: pin / unpin
                            const id = it.entry ? it.entry.id : it.appId
                            const p = (Config.data.pinned || []).slice()
                            const i = p.indexOf(id)
                            if (i >= 0) p.splice(i, 1); else p.push(id)
                            Config.set("pinned", p)
                            Sound.play("toggle")
                        }
                    }
                }
            }
        }

        // separator + overview + launcher
        Item {
            width: 24; height: dock.iconSize * 2
            Rectangle { x: 11; y: dock.iconSize * 0.75; width: 2; height: dock.iconSize * 0.7; radius: Theme.r(1); color: Qt.rgba(1, 1, 1, 0.5) }
        }
        Item {
            width: dock.slot; height: dock.iconSize * 2
            GlossOrb {
                width: 46; height: 46
                anchors.horizontalCenter: parent.horizontalCenter
                y: dock.iconSize * 1.25 - 50
                color: Theme.mint; color2: Theme.teal
                glyph: "󰕰"; glyphSize: 20
                onClicked: Niri.dispatch(["toggle-overview"])
            }
        }
        Item {
            width: dock.slot; height: dock.iconSize * 2
            GlossOrb {
                width: 46; height: 46
                anchors.horizontalCenter: parent.horizontalCenter
                y: dock.iconSize * 1.25 - 50
                color: Theme.accent; color2: Theme.ocean
                glyph: "󰀻"; glyphSize: 20
                sound: "swoosh"
                onClicked: Ui.launcher = !Ui.launcher
            }
        }
    }

    // magnification tracks the pointer even over the icons' own MouseAreas
    HoverHandler {
        id: hover
        onPointChanged: dock.mouseX = hovered ? point.position.x : -1000
        onHoveredChanged: if (!hovered) { dock.mouseX = -1000; if (dock.autoHide) holdOpen.restart() }
    }
}
