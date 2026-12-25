import QtQuick
import qs.core
import qs.components
import "ControlItems.js" as Items

// Lies over one tile or panel while the control center is being edited:
// takes its clicks, drags it about, and holds the − and size buttons.
Item {
    id: cover
    required property var panel     // the control center
    required property var list      // its rows
    required property Item tiles
    required property Flickable view
    required property string cid
    required property string size
    required property int row
    readonly property string sizes: (Items.byId(cid) || { sizes: "w" }).sizes

    Rectangle { anchors.fill: parent; radius: Theme.r(20); color: "transparent"
        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, ma.containsMouse || ma.held ? 0.95 : 0.55) }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property bool held: false
        property point grab             // where on the tile it was taken
        property point down             // and where on the board
        property point swapped          // where the pointer was at the last move
        property int still: 0           // moves made without it going anywhere
        // the pointer, kept as a place in the panel: the tile this lies on
        // moves with it, and the tiles scroll under it
        property point seen
        function at() { return cover.view.mapToItem(cover.tiles, seen.x, seen.y) }
        onPressed: m => { seen = mapToItem(cover.view, m.x, m.y); grab = Qt.point(mouseX, mouseY); down = at(); swapped = Qt.point(-99, -99); still = 0 }
        onPositionChanged: m => { if (pressed) { seen = mapToItem(cover.view, m.x, m.y); follow() } }
        onReleased: drop()
        onCanceled: drop()
        function drop() { held = false; if (cover.panel.dragId === cover.cid) cover.panel.dragId = "" }
        function follow() {
            const p = at()
            if (!held) {
                if (Math.hypot(p.x - down.x, p.y - down.y) < 6) return
                held = true; cover.panel.dragId = cover.cid
            }
            cover.panel.dragX = p.x - grab.x; cover.panel.dragY = p.y - grab.y
        }
        // takes the place of whatever the pointer is over
        function place() {
            const p = at()
            let to = -1
            if (p.y > cover.tiles.height) to = cover.list.count - 1
            else {
                const c = cover.tiles.childAt(p.x, p.y)
                if (c && c.cid !== undefined && c.cid !== cover.cid) to = c.index
            }
            if (to < 0 || to === cover.row) return
            // the others shift underneath a pointer that's holding still:
            // a few moves settle it, more would go round in circles
            if (Math.hypot(p.x - swapped.x, p.y - swapped.y) >= 24) still = 0
            else if (++still > 3) return
            swapped = p
            cover.list.move(cover.row, to, 1); cover.panel.touched()
        }
    }
    // a little slower than the others take to slide aside
    Timer { interval: Theme.fast + 40; repeat: true; triggeredOnStart: true; running: ma.held; onTriggered: ma.place() }
    // near the panel's top or bottom, a drag scrolls it
    Timer {
        interval: 16; repeat: true
        running: ma.held && cover.view.scrolls
        onTriggered: {
            const y = ma.seen.y, f = cover.view
            const d = y < 40 ? -8 : y > f.height - 40 ? 8 : 0
            const next = Math.max(-f.topMargin, Math.min(f.contentHeight - f.height, f.contentY + d))
            if (d && next !== f.contentY) { f.contentY = next; ma.follow() }
        }
    }

    component Badge: Rectangle {
        id: b
        property string glyph: ""
        signal clicked()
        width: 24; height: 24; radius: 12
        border.width: 1.5; border.color: "white"
        scale: bma.containsMouse ? 1.15 : 1
        Glyph { anchors.centerIn: parent; text: b.glyph; size: 14; color: "white" }
        MouseArea { id: bma; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }
    Badge {
        visible: !ma.held
        anchors { left: parent.left; top: parent.top; topMargin: -5 }     // the panel's edge cuts off what's outside
        color: Theme.coral; glyph: "󰍴"
        onClicked: { Sound.play("bubble", 0.5); const p = cover.panel, l = cover.list, i = cover.row; l.remove(i); p.touched() }
    }
    Badge {
        visible: !ma.held && cover.sizes.length > 1
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: -5 }
        color: Theme.ocean; glyph: "󰩨"
        onClicked: {
            Sound.play("toggle", 0.4)
            const s = cover.sizes, next = s[(s.indexOf(cover.size) + 1) % s.length]
            cover.list.setProperty(cover.row, "size", next); cover.panel.touched()
        }
    }
}
