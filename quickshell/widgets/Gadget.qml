import QtQuick
import qs.core
import qs.services
import qs.components

// Base for every desktop gadget. Each one on the desktop is an instance
// in GadgetStore (uid → type, position, spec). Drag to move (saved);
// right-click for Edit / Duplicate / Export / Remove. Floats in with a
// little stagger when the desktop appears and breathes gently while idle.
Item {
    id: g
    property string name: ""
    property string uid: ""          // GadgetStore instance id (empty in previews)
    property bool preview: false     // drawn in the Studio: no dragging, no menu
    property string title: ""
    property bool glass: true
    property real radius: Theme.r(26)
    property int order: 0
    default property alias content: holder.data
    property alias panel: card

    visible: preview || Ui.gadgets
    width: 240; height: 180

    opacity: preview ? 1 : 0
    scale: preview ? 1 : 0.85
    Component.onCompleted: {
        const i = uid ? GadgetStore.get(uid) : null
        if (i) { x = i.x; y = i.y }
        if (!preview) appear.start()
    }
    SequentialAnimation {
        id: appear
        PauseAnimation { duration: Theme.animate ? 120 + g.order * 70 : 0 }
        ParallelAnimation {
            NumberAnimation { target: g; property: "opacity"; to: 1; duration: Theme.normal }
            NumberAnimation { target: g; property: "scale"; to: 1; duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
        }
    }

    // idle float
    property real bob: 0
    SequentialAnimation on bob {
        running: Theme.desktopAmbient && Theme.motion >= 1 && !drag.active && !g.preview
        loops: Animation.Infinite
        NumberAnimation { to: -3; duration: 2600 + (g.order * 337) % 1500; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0; duration: 2600 + (g.order * 337) % 1500; easing.type: Easing.InOutSine }
    }
    transform: Translate { y: g.bob }

    GlassPanel {
        id: card
        anchors.fill: parent
        visible: g.glass
        radius: g.radius
        shadow: true
    }
    Label {
        visible: g.glass && g.title.length > 0
        x: 16; y: 10
        text: g.title
        size: 11; font.weight: Font.Bold; color: Theme.textDim
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.2
    }
    Item { id: holder; anchors.fill: parent }

    // drag anywhere that isn't an interactive child
    DragHandler {
        id: drag
        enabled: !g.preview && g.uid !== ""
        target: g
        cursorShape: Qt.ClosedHandCursor
        onActiveChanged: {
            if (!active) { GadgetStore.move(g.uid, g.x, g.y); Sound.play("drop", 0.4) }
        }
    }
    Connections {
        target: GadgetStore
        function onRelocated(uid, x, y) { if (uid === g.uid) { slideX.to = x; slideY.to = y; slide.restart() } }
    }
    ParallelAnimation {
        id: slide
        NumberAnimation { id: slideX; target: g; property: "x"; duration: Theme.slow; easing.type: Easing.OutBack }
        NumberAnimation { id: slideY; target: g; property: "y"; duration: Theme.slow; easing.type: Easing.OutBack }
    }
    TapHandler {
        enabled: !g.preview && g.uid !== ""
        acceptedButtons: Qt.RightButton
        onTapped: ev => {
            const p = g.mapToItem(null, ev.position.x, ev.position.y)
            Ui.gadgetMenu = { uid: g.uid, x: p.x, y: p.y }
            Sound.play("toggle", 0.4)
        }
    }

    // Hover tools, like Vista's sidebar gadgets: × removes, and on a custom
    // gadget the wrench opens it in the Studio. Inside the gadget's own
    // bounds, so they're in the desktop layer's input region.
    HoverHandler { id: hover; enabled: !g.preview && g.uid !== "" }
    Row {
        z: 100
        visible: opacity > 0
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        anchors { top: parent.top; right: parent.right; topMargin: 6; rightMargin: 8 }
        spacing: 4
        GlossOrb {
            visible: g.name === "custom"
            width: 22; height: 22; halo: false
            glyph: "󰏫"; glyphSize: 11
            color: Theme.accent
            onClicked: Ui.openStudio("edit", g.uid)
        }
        GlossOrb {
            width: 22; height: 22; halo: false
            glyph: "󰅖"; glyphSize: 11
            color: Theme.coral; color2: "#B03A30"
            sound: ""
            onClicked: GadgetStore.remove(g.uid)
        }
    }
}
