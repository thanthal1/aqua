import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.components
import "ControlItems.js" as Items

// The Aqua Control Center: a tall glass column that glides in from the
// right edge. What's in it is yours to arrange: the pencil turns on editing
// (move, resize, remove, add), and Save keeps it. ControlItem.qml draws the
// things in it.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool primary: Quickshell.screens.length < 2 || modelData === Screens.popup
    visible: primary && (Ui.control || panel.x < w.width - 2)

    WlrLayershell.namespace: "aqua-control"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.control ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; right: true; left: true }
    color: "transparent"

    BackgroundEffect.blurRegion: Region {
        x: panel.x; y: panel.y; width: panel.width; height: panel.height; radius: Theme.r(32)
    }


    MouseArea { anchors.fill: parent; onClicked: if (!w.editing) Ui.control = false }     // a stray click mustn't lose your edits

    GlassPanel {
        id: panel
        width: 420
        // under the bar; with the bar at the bottom, from the top corner
        y: Ui.barBottom ? 12 + Ui.frameT : Ui.barReach
        // as tall as what's in it, up to the screen's room (and clear of the dock)
        height: Math.min(w.height - y - Ui.dockReach - (Ui.barBottom ? Ui.barReach : 0), col.implicitHeight + 16 + 20 + 20)
        Behavior on height { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
        x: Ui.control ? w.width - width - 12 - Ui.frameT : w.width + 30
        Behavior on x { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
        radius: Theme.r(32)
        tint: Qt.rgba(0.78, 0.94, 1.0, 0.22 - Theme.clarity * 0.1)
        tintBottom: Theme.alpha(Theme.ocean, 0.5)

        MouseArea { anchors.fill: parent }   // swallow clicks
        focus: true
        Keys.onEscapePressed: if (w.editing) w.cancelEdit(); else Ui.control = false

        // The list scrolls inside the panel's rounded glass. It isn't cut off
        // in a straight line: it fades out over the top and bottom 22px, so
        // nothing shows a square corner against the round panel.
        Item {
            id: fadeMask
            anchors.fill: flick
            visible: false
            layer.enabled: true
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: Math.min(0.5, 22 / Math.max(1, fadeMask.height)); color: "white" }
                    GradientStop { position: Math.max(0.5, 1 - 22 / Math.max(1, fadeMask.height)); color: "white" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }
        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 18
            anchors.topMargin: 10; anchors.bottomMargin: 10
            contentHeight: col.implicitHeight + 16
            topMargin: 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            readonly property bool scrolls: contentHeight > height
            // its own lane, right of the content, never on top of it
            ScrollBar.vertical: ScrollBar {
                parent: flick.parent
                anchors { top: flick.top; bottom: flick.bottom; right: flick.right; rightMargin: -12
                          topMargin: 18; bottomMargin: 18 }
                width: 6
                policy: flick.scrolls ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            }
            // the fade at the scroll edges. Its layer turns translucent white
            // into translucent grey, which dark glass wears well but light glass
            // (Zen, DORFic) doesn't: there, tiles must stay light under dark text
            layer.enabled: !Theme.lightGlass
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: fadeMask
                maskThresholdMin: 0.0
                maskSpreadAtMin: 1.0
            }

            ColumnLayout {
                id: col
                width: flick.width
                spacing: 14

                // header: user + battery + uptime
                RowLayout {
                    visible: !w.editing
                    Layout.fillWidth: true
                    spacing: 10
                    GlossOrb {
                        Layout.preferredWidth: 52; Layout.preferredHeight: 52
                        color: Theme.mint; color2: Theme.teal
                        image: UserInfo.face
                        glyph: UserInfo.face ? "" : "󰀄"; glyphSize: 26
                        sound: ""
                        onClicked: { Ui.control = false; Ui.openSettings("general") }
                    }
                    Column {
                        Layout.fillWidth: true
                        Label { text: UserInfo.name; display: true; size: 20; font.weight: Font.Bold }
                        Label {
                            width: parent.width; elide: Text.ElideRight
                            text: "up " + Math.floor(Sys.uptimeH) + "h " + Math.round((Sys.uptimeH % 1) * 60) + "m"
                                  + (UPower.displayDevice && UPower.displayDevice.isLaptopBattery ? "  ·  󰁹 " + Math.round(UPower.displayDevice.percentage * 100) + "%" : "")
                            size: 12; color: Theme.textDim
                        }
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.sky; color2: Theme.ocean; glyph: "󰏫"; glyphSize: 16
                        onClicked: Ui.editControl()
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.mint; color2: Theme.ocean; glyph: "󰒓"; glyphSize: 17
                        onClicked: Ui.openSettings("general")
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.accent; glyph: "󰌾"; glyphSize: 16
                        onClicked: { Ui.control = false; Session.lock() }
                    }
                    GlossOrb {
                        Layout.preferredWidth: 38; Layout.preferredHeight: 38
                        color: Theme.coral; color2: "#B03A30"; glyph: "󰐥"; glyphSize: 16
                        onClicked: { Ui.control = false; Session.menu = true }
                    }
                }

                // while editing: Cancel, Reset, Save in the header's place
                Loader { active: w.editing; visible: active; Layout.fillWidth: true; sourceComponent: editHeader }

                // ── the tiles and panels ────────────────────────────────
                // Four columns, filled in order (settings.controlItems).
                Flow {
                    id: board
                    Layout.fillWidth: true
                    spacing: 10
                    readonly property real unit: (width - 3 * spacing) / 4
                    move: Transition { enabled: w.editing && Theme.animate
                        NumberAnimation { properties: "x,y"; duration: Theme.fast; easing.type: Easing.OutCubic } }
                    Repeater {
                        model: rows
                        Item {
                            id: cell
                            required property string cid
                            required property string size
                            required property int index
                            readonly property bool dragged: w.editing && w.dragId === cid
                            // the player's card and the brightness come and go
                            // with a player and a backlight, except while editing
                            visible: cid === "wifiList" ? Ui.wifiList : cid === "btList" ? Ui.btList : w.editing
                                || (cid === "media" ? Media.player !== null : cid === "brightness" ? Brightness.available : true)
                            width: size === "s" ? board.unit : size === "m" ? board.unit * 2 + board.spacing : board.width
                            height: body.height
                            z: dragged ? 10 : 0
                            Item {
                                id: body
                                width: cell.width; height: item.height
                                // under the pointer while dragged, wherever its place is by now
                                x: cell.dragged ? w.dragX - cell.x : 0
                                y: cell.dragged ? w.dragY - cell.y : 0
                                scale: cell.dragged ? 1.05 : 1
                                rotation: w.editing && !cell.dragged ? w.wiggle * (cell.index % 2 ? 1 : -1) * 60 / cell.width : 0
                                ControlItem {
                                    id: item
                                    cid: cell.cid
                                    width: cell.width
                                    // a picker is only made while it's open
                                    active: cell.cid === "wifiList" ? Ui.wifiList : cell.cid === "btList" ? Ui.btList : true
                                }
                                Loader { anchors.fill: parent; active: w.editing
                                    sourceComponent: EditCover { panel: w; list: rows; tiles: board; view: flick; cid: cell.cid; size: cell.size; row: cell.index } }
                            }
                        }
                    }
                }
                Loader { active: w.editing; visible: active; Layout.fillWidth: true; sourceComponent: editShelf }
                Item { Layout.preferredHeight: 6 }
            }
        }
    }

    onVisibleChanged: if (Ui.control) Notifs.unread = 0

    // ── what's in it, and changing that ─────────────────────────────────
    // `rows` is the arrangement shown. Editing changes only that; Save
    // writes it to settings.controlItems and Cancel reads the saved one back.
    readonly property bool editing: Ui.controlEdit && primary
    readonly property var saved: Config.data.controlItems
    onSavedChanged: if (!editing) rebuild()
    onEditingChanged: { dragId = ""; rebuild() }
    Component.onCompleted: rebuild()
    ListModel { id: rows }
    property string shown: ""       // what `rows` was built from
    function rebuild() { arrange(Items.parse(Array.prototype.slice.call(saved || []))) }
    function arrange(l) {
        // the open Wi-Fi and Bluetooth lists go after the tiles, before the panels
        if (!editing) {
            let at = l.findIndex(r => Items.byId(r.cid).block)
            if (at < 0) at = l.length
            l = l.slice(0, at).concat([{ cid: "wifiList", size: "w" }, { cid: "btList", size: "w" }], l.slice(at))
        }
        const key = JSON.stringify(l)
        if (key === shown) return
        // change what differs, so the tiles that stay aren't made again
        for (let i = rows.count - 1; i >= 0; i--) if (!l.some(r => r.cid === rows.get(i).cid)) rows.remove(i)
        for (let i = 0; i < l.length; i++) {
            let j = i
            while (j < rows.count && rows.get(j).cid !== l[i].cid) j++
            if (j === rows.count) rows.insert(i, l[i])
            else { if (j !== i) rows.move(j, i, 1); if (rows.get(i).size !== l[i].size) rows.setProperty(i, "size", l[i].size) }
        }
        shown = key
    }
    function current() { const l = []; for (let i = 0; i < rows.count; i++) l.push({ cid: rows.get(i).cid, size: rows.get(i).size }); return l }
    function has(id) { for (let i = 0; i < rows.count; i++) if (rows.get(i).cid === id) return true; return false }
    function touched() { shown = ""; edits++ }
    property int edits: 0           // so the shelf looks again
    function addItem(it) {
        // tiles join the tiles, panels go to the end
        let at = rows.count
        if (!it.block) for (let i = 0; i < rows.count; i++) if (Items.byId(rows.get(i).cid).block) { at = i; break }
        rows.insert(at, { cid: it.id, size: it.size }); touched()
    }
    function saveEdit() { const l = Items.format(current()); Config.set("controlItems", l); shown = ""; Ui.controlEdit = false }
    function cancelEdit() { shown = ""; Ui.controlEdit = false }

    property string dragId: ""
    property real dragX: 0          // where the dragged one is, on the board
    property real dragY: 0
    property real wiggle: 0
    SequentialAnimation on wiggle {
        running: w.editing && Ui.control && Theme.ambient && w.dragId === ""; loops: Animation.Infinite
        onRunningChanged: if (!running) w.wiggle = 0
        NumberAnimation { to: 1; duration: 130 }
        NumberAnimation { to: -1; duration: 260 }
        NumberAnimation { to: 0; duration: 130 }
    }
    // looking for Bluetooth devices only while their list is showing
    readonly property bool btScanning: Ui.btList && Ui.control && BluetoothService.enabled
    onBtScanningChanged: BluetoothService.setScan(btScanning)

    Component {
        id: editHeader
        ColumnLayout {
            spacing: 6
            RowLayout {
                spacing: 8
                Label { text: "Edit controls"; display: true; size: 20; font.weight: Font.Bold; Layout.fillWidth: true }
                StudioButton { text: "Cancel"; onClicked: w.cancelEdit() }
                StudioButton { text: "Save"; primary: true; onClicked: w.saveEdit() }
            }
            Label { text: "Drag to move. Use − to remove, and the corner to change the size."; size: 12; color: Theme.textDim
                    Layout.fillWidth: true; wrapMode: Text.Wrap }
        }
    }
    // what isn't placed, to add
    Component {
        id: editShelf
        ColumnLayout {
            id: shelf
            spacing: 10
            readonly property var unplaced: w.edits >= 0 && w.shown !== null ? Items.list.filter(x => !w.has(x.id)) : []
            RowLayout {
                Label { text: "Add"; size: 14; font.weight: Font.Bold; Layout.fillWidth: true }
                Label { text: "Reset to AQUA's own"; size: 12; color: Theme.ice
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: { Sound.play("bubble"); w.arrange(Items.standard()); w.edits++ } } }
            }
            Label { visible: shelf.unplaced.length === 0; text: "Everything's in the panel."; size: 12; color: Theme.textDim }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: shelf.unplaced
                    Rectangle {
                        id: chip
                        required property var modelData
                        width: chipRow.implicitWidth + 24; height: 34; radius: Theme.r(17)
                        color: Qt.rgba(1, 1, 1, chipMa.containsMouse ? 0.3 : 0.14)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, chipMa.containsMouse ? 0.8 : 0.35)
                        Row { id: chipRow; anchors.centerIn: parent; spacing: 6
                            Glyph { text: "󰐕"; size: 13; color: Theme.mint; anchors.verticalCenter: parent.verticalCenter }
                            Glyph { text: chip.modelData.g; size: 15; anchors.verticalCenter: parent.verticalCenter }
                            Label { text: chip.modelData.t; size: 12; anchors.verticalCenter: parent.verticalCenter } }
                        MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sound.play("bubble", 0.5); w.addItem(chip.modelData) } }
                    }
                }
            }
        }
    }
}
