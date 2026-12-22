import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.components

// The desktop gadget layer. Sits on the Bottom layer: above the wallpaper,
// below windows, so gadgets live on the desktop and on empty workspaces.
// Input only lands on the gadgets themselves; everywhere else clicks fall
// through to the wallpaper.
//
// What's on it comes from GadgetStore (~/.config/aqua/desktop-gadgets.json):
// add and remove gadgets in the Gadget Studio (right-click the desktop,
// or Mod+Shift+G). Drag a gadget to move it; right-click one for its menu;
// Mod+G hides them all.
PanelWindow {
    id: desk
    required property var modelData
    screen: modelData
    // every screen has a layer; each shows the gadgets placed on it
    readonly property string here: modelData ? modelData.name : ""
    readonly property bool primary: GadgetStore.onScreen(here)

    WlrLayershell.namespace: "aqua-gadgets"
    WlrLayershell.layer: WlrLayer.Bottom
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    readonly property real sw: width
    readonly property real sh: height
    readonly property bool menuOpen: Ui.gadgetMenu !== null && GadgetStore.screenOf(Ui.gadgetMenu.uid) === here

    // every live gadget item, for the input mask and blur regions
    property var all: []
    function collect() {
        const out = []
        for (let i = 0; i < rep.count; i++) {
            const l = rep.itemAt(i)
            if (l && l.item) out.push(l.item)
        }
        all = out
    }

    mask: Region {
        regions: desk.menuOpen ? [whole] : hits.instances
    }
    Region { id: whole; x: 0; y: 0; width: desk.width; height: desk.height }
    Variants {
        id: hits
        model: desk.all
        Region {
            required property var modelData
            readonly property bool on: modelData.visible
            x: on ? modelData.x : 0; y: on ? modelData.y : 0
            width: on ? modelData.width : 0; height: on ? modelData.height : 0
        }
    }
    BackgroundEffect.blurRegion: Region { regions: blurs.instances }
    Variants {
        id: blurs
        model: desk.all.filter(g => g.glass)
        Region {
            required property var modelData
            readonly property bool on: modelData.visible
            x: on ? modelData.x : 0; y: on ? modelData.y : 0
            width: on ? modelData.width : 0; height: on ? modelData.height : 0
            radius: modelData.radius
        }
    }

    // a click anywhere while the menu is open closes it
    MouseArea {
        anchors.fill: parent
        visible: desk.menuOpen
        acceptedButtons: Qt.AllButtons
        onPressed: Ui.gadgetMenu = null
    }

    Repeater {
        id: rep
        model: GadgetStore.model
        onItemRemoved: Qt.callLater(desk.collect)
        // Loader at the origin, sized to its gadget, so gadget x/y are layer coordinates
        delegate: Loader {
            required property string uid
            required property string type
            required property int index
            active: GadgetStore.screenOf(uid) === desk.here
            Component.onCompleted: setSource(GadgetStore.fileFor(type), { uid: uid, order: index })
            onLoaded: desk.collect()
        }
    }

    // ── right-click menu ─────────────────────────────────────────────────
    Item {
        id: menu
        visible: desk.menuOpen
        readonly property var inst: Ui.gadgetMenu ? GadgetStore.get(Ui.gadgetMenu.uid) : null
        readonly property bool custom: inst !== null && inst.type === "custom"
        width: 214
        height: col.implicitHeight + 20
        x: Ui.gadgetMenu ? Math.min(Ui.gadgetMenu.x, desk.width - width - 8) : 0
        y: Ui.gadgetMenu ? Math.min(Ui.gadgetMenu.y, desk.height - height - 8) : 0

        GlassPanel { anchors.fill: parent; radius: Theme.r(18); shadow: true }
        MouseArea { anchors.fill: parent }   // swallow clicks between rows
        Column {
            id: col
            x: 10; y: 10; width: parent.width - 20
            spacing: 2
            Label {
                width: parent.width; leftPadding: 8; bottomPadding: 4
                text: GadgetStore.title(menu.inst)
                size: 11; font.weight: Font.Bold; color: Theme.textDim
                font.capitalization: Font.AllUppercase; font.letterSpacing: 1.2
                elide: Text.ElideRight
            }
            Repeater {
                model: [
                    { g: "󰏫", t: "Edit…",             a: "edit",   show: menu.custom },
                    { g: "󰆏", t: "Duplicate",         a: "dup",    show: true },
                    { g: "󰈔", t: "Export as JSON",    a: "export", show: true },
                    { g: "󰍹", t: "Move to " + (Screens.next(desk.here) ? Screens.next(desk.here).name : ""), a: "screen", show: Screens.many },
                    { g: "󰐕", t: "Add gadgets…",      a: "add",    show: true },
                    { g: "󰆴", t: "Remove",            a: "remove", show: true }
                ].filter(r => r.show)
                delegate: Rectangle {
                    required property var modelData
                    width: col.width; height: 34; radius: Theme.r(11)
                    color: ma.containsMouse ? Qt.rgba(1, 1, 1, 0.32) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Glyph {
                        x: 10; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.g; size: 16
                        color: modelData.a === "remove" ? Theme.coral : Theme.accent
                    }
                    Label {
                        x: 38; anchors.verticalCenter: parent.verticalCenter
                        text: modelData.t; size: 13
                        color: modelData.a === "remove" ? Theme.coral : Theme.text
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const uid = Ui.gadgetMenu.uid
                            Ui.gadgetMenu = null
                            switch (modelData.a) {
                            case "edit": Ui.openStudio("edit", uid); break
                            case "dup": GadgetStore.duplicate(uid); break
                            case "export": GadgetStore.exportGadget(uid); break
                            case "screen": GadgetStore.moveToScreen(uid, Screens.next(desk.here)); break
                            case "add": Ui.openStudio("add"); break
                            case "remove": GadgetStore.remove(uid); break
                            }
                        }
                    }
                }
            }
        }
    }
}
