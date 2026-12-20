import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.components

// Gadget Studio: a real (floating, glass) window for managing gadgets.
//   Add        every built-in (live previews), your library of JSON gadgets
//              in ~/.config/aqua/gadgets/, a blank custom gadget, or paste
//              JSON from the clipboard
//   Desktop    what's on the desktop: edit, duplicate, export, remove
//   Editor     build a custom gadget: body, LCD lines fed by commands,
//              keys that run commands, a status LED; live preview
// Open it: right-click the desktop, Mod+Shift+G, or a gadget's menu.
// Anything imported is shown with the commands it would run, and runs
// nothing until you allow it.
Scope {
    id: studio

    Loader {
        active: Ui.studio
        sourceComponent: FloatingWindow {
            id: win
            title: "AQUA Gadget Studio"
            visible: true
            color: "transparent"
            implicitWidth: 1080
            implicitHeight: 720
            minimumSize: Qt.size(900, 600)
            onClosed: Ui.studio = false

            // ── editor draft ────────────────────────────────────────────
            property var draft: null
            property bool dirty: false
            readonly property var editing: { GadgetStore.rev; return Ui.studioEdit ? GadgetStore.get(Ui.studioEdit) : null }
            readonly property bool canEdit: editing !== null && editing.type === "custom"
            function load() {
                draft = canEdit ? JSON.parse(JSON.stringify(editing.spec)) : null
                dirty = false
            }
            onCanEditChanged: load()
            Connections { target: Ui; function onStudioEditChanged() { win.load() } }
            Component.onCompleted: { load(); GadgetStore.refreshLibrary() }

            function mut(fn) { const d = JSON.parse(JSON.stringify(draft)); fn(d); draft = d; dirty = true }
            function save() {
                if (!canEdit || !draft) return
                GadgetStore.update(Ui.studioEdit, draft)
                dirty = false
                Sound.play("drop")
            }
            function newCustom() {
                const s = Quickshell.screens[0]
                const uid = GadgetStore.add("custom", GadgetStore.blankSpec(), (s ? s.width : 1600) / 2 - 145, 220)
                Ui.studioEdit = uid
                Ui.studioTab = "edit"
            }

            // ── import review ───────────────────────────────────────────
            property var pending: null      // parse() result waiting for a decision
            function offer(p) {
                if (!p.ok) { Quickshell.execDetached(["notify-send", "-a", "AQUA", "Couldn't import gadget", p.error]); Sound.play("error"); return }
                if (p.commands.length === 0) { GadgetStore.addParsed(p, undefined, undefined, true); return }
                pending = p
            }
            Process {
                id: paste
                command: ["sh", "-c", "wl-paste --no-newline 2>/dev/null | head -c 65536"]
                stdout: StdioCollector { onStreamFinished: win.offer(GadgetStore.parse(text)) }
            }

            // ── chrome ──────────────────────────────────────────────────
            Rectangle {
                anchors.fill: parent
                radius: Theme.r(22)
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.alpha(Theme.deep, 0.80) }
                    GradientStop { position: 0.5; color: Theme.alpha(Theme.ocean, 0.62) }
                    GradientStop { position: 1; color: Theme.alpha(Theme.deep, 0.86) }
                }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
                // top gloss
                Rectangle {
                    x: 1; y: 1; width: parent.width - 2; height: 76; radius: Theme.r(21)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.30) * Theme.glassGloss) }
                        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0.0) * Theme.glassGloss) }
                    }
                }
                // caustic bubbles
                Repeater {
                    model: 18
                    Rectangle {
                        required property int index
                        readonly property real s: 6 + (index * 7) % 22
                        x: (index * 211) % (win.width - 40) + 10
                        y: win.height - 30 - (index * 97) % (win.height - 80)
                        width: s; height: s; radius: Theme.r(s / 2)
                        color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
                        SequentialAnimation on y {
                            running: Theme.animate; loops: Animation.Infinite
                            NumberAnimation { to: 70; duration: 14000 + index * 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: win.height - 30; duration: 0 }
                        }
                    }
                }
            }

            // header
            Item {
                id: header
                x: 0; y: 0; width: parent.width; height: 70
                GlossOrb { x: 20; y: 15; width: 40; height: 40; glyph: "󰖲"; glyphSize: 19; halo: false }
                Column {
                    x: 72; anchors.verticalCenter: parent.verticalCenter
                    Label { text: "Gadget Studio"; display: true; size: 22; font.weight: Font.Black }
                    Label { text: GadgetStore.model.count + " on your desktop"; size: 11; color: Theme.textDim }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Repeater {
                        model: [ { k: "add", t: "Add gadgets", g: "󰐕" }, { k: "desktop", t: "On your desktop", g: "󰍹" }, { k: "edit", t: "Editor", g: "󰏫" } ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool on: Ui.studioTab === modelData.k
                            width: tl.implicitWidth + 50; height: 36; radius: Theme.r(18)
                            gradient: Gradient {
                                GradientStop { position: 0; color: on ? Qt.lighter(Theme.aqua, 1.25) : Qt.rgba(1, 1, 1, tma.containsMouse ? 0.22 : 0.10) }
                                GradientStop { position: 0.5; color: on ? Theme.aqua : Qt.rgba(1, 1, 1, tma.containsMouse ? 0.12 : 0.04) }
                                GradientStop { position: 1; color: on ? Theme.ocean : Qt.rgba(1, 1, 1, 0.08) }
                            }
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, on ? 0.9 : 0.3)
                            Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData.g; size: 15 }
                            Label { id: tl; x: 36; anchors.verticalCenter: parent.verticalCenter; text: modelData.t; size: 13; font.weight: Font.DemiBold }
                            MouseArea { id: tma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Ui.studioTab = modelData.k; Sound.play("toggle", 0.5) } }
                        }
                    }
                }
                GlossOrb {
                    anchors.right: parent.right; anchors.rightMargin: 20; y: 19
                    width: 32; height: 32; glyph: "󰅖"; glyphSize: 15; halo: false
                    color: Theme.coral; color2: Qt.darker(Theme.coral, 1.5)
                    onClicked: Ui.studio = false
                }
            }

            // ── Add ─────────────────────────────────────────────────────
            Flickable {
                id: addTab
                visible: Ui.studioTab === "add"
                anchors { fill: parent; topMargin: 78; leftMargin: 20; rightMargin: 12; bottomMargin: 14 }
                contentHeight: addCol.implicitHeight + 20
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: addCol
                    width: addTab.width - 8
                    spacing: 14

                    // make your own / import
                    Row {
                        spacing: 10
                        StudioButton { glyph: "󰏬"; text: "New custom gadget"; primary: true; onClicked: win.newCustom() }
                        StudioButton { glyph: "󰆒"; text: "Paste JSON from clipboard"; onClicked: paste.running = true }
                        StudioButton { glyph: "󰉋"; text: "Open library folder"
                            onClicked: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && xdg-open "$1"', "sh", GadgetStore.libraryDir]) }
                        StudioButton { glyph: "󰑐"; text: "Rescan"; onClicked: GadgetStore.refreshLibrary() }
                    }

                    SectionLabel { text: "Your library  ·  ~/.config/aqua/gadgets"; visible: true }
                    Label {
                        visible: GadgetStore.library.length === 0
                        text: "Exported gadgets and .json files you drop in that folder show up here."
                        size: 12; color: Theme.textDim
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        Repeater {
                            model: GadgetStore.library
                            delegate: Rectangle {
                                required property var modelData
                                width: 250; height: 74; radius: Theme.r(16)
                                color: Qt.rgba(1, 1, 1, lma.containsMouse ? 0.20 : 0.11)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
                                GlossOrb {
                                    x: 12; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; halo: false
                                    glyph: !modelData.ok ? "󰀦" : modelData.type === "custom" ? "󰏬" : (GadgetStore.info(modelData.type) || {}).glyph || "󰖲"
                                    glyphSize: 17
                                    color: modelData.ok ? (modelData.spec ? modelData.spec.body.color : Theme.aqua) : Theme.coral
                                    mouseArea.enabled: false
                                }
                                Column {
                                    x: 62; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 74
                                    Label { width: parent.width; text: modelData.ok ? modelData.title : modelData.file; size: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Label { width: parent.width; size: 11; color: modelData.ok ? Theme.textDim : Theme.coral; elide: Text.ElideRight
                                        text: !modelData.ok ? modelData.error : modelData.commands.length ? modelData.commands.length + " command" + (modelData.commands.length > 1 ? "s" : "") + " · " + modelData.file : modelData.file }
                                }
                                MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; enabled: modelData.ok
                                    cursorShape: Qt.PointingHandCursor; onClicked: win.offer(modelData) }
                            }
                        }
                    }

                    SectionLabel { text: "Built in" }
                    Flow {
                        width: parent.width
                        spacing: 12
                        Repeater {
                            model: GadgetStore.catalogue
                            delegate: Rectangle {
                                id: card
                                required property var modelData
                                readonly property int count: { GadgetStore.rev; let n = 0; for (let i = 0; i < GadgetStore.model.count; i++) if (GadgetStore.model.get(i).type === modelData.type) n++; return n }
                                width: 236; height: 214; radius: Theme.r(20)
                                color: Qt.rgba(1, 1, 1, cma.containsMouse ? 0.20 : 0.10)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, cma.containsMouse ? 0.6 : 0.28)
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                // live preview, scaled to fit
                                Item {
                                    id: stage
                                    x: 10; y: 8; width: parent.width - 20; height: 140
                                    clip: true
                                    Loader {
                                        id: pv
                                        asynchronous: true
                                        Component.onCompleted: setSource(GadgetStore.fileFor(card.modelData.type), { preview: true })
                                        readonly property real k: item ? Math.min(1, Math.min(stage.width / item.width, stage.height / item.height) * 0.92) : 1
                                        scale: k
                                        transformOrigin: Item.TopLeft
                                        x: item ? (stage.width - item.width * k) / 2 : 0
                                        y: item ? (stage.height - item.height * k) / 2 : 0
                                    }
                                }
                                Column {
                                    x: 14; y: 152; width: parent.width - 28
                                    Label { text: card.modelData.title; size: 14; font.weight: Font.Bold }
                                    Label { width: parent.width; text: card.modelData.desc; size: 11; color: Theme.textDim; elide: Text.ElideRight }
                                }
                                Rectangle {
                                    visible: card.count > 0
                                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 8
                                    width: 64; height: 20; radius: Theme.r(10)
                                    color: Theme.alpha(Theme.lime, 0.85)
                                    Label { anchors.centerIn: parent; text: card.count > 1 ? "×" + card.count : "On desktop"; size: 9; font.weight: Font.Bold; color: Theme.deep }
                                }
                                // the whole card is the add button (previews don't take clicks)
                                MouseArea {
                                    id: cma
                                    anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const h = GadgetStore.homeOf(card.modelData.type)
                                        GadgetStore.add(card.modelData.type, undefined, h[0] + card.count * 30, h[1] + card.count * 30)
                                    }
                                }
                                Rectangle {
                                    anchors.horizontalCenter: stage.horizontalCenter; y: stage.y + stage.height - 34
                                    width: 90; height: 28; radius: Theme.r(14)
                                    opacity: cma.containsMouse ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                                    gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(Theme.lime, 1.15) } GradientStop { position: 1; color: Theme.mix(Theme.lime, Theme.ocean, 0.35) } }
                                    border.width: 1; border.color: "white"
                                    Label { anchors.centerIn: parent; text: "＋ Add"; size: 12; font.weight: Font.Bold; color: Theme.deep }
                                }
                            }
                        }
                    }
                }
            }

            // ── On your desktop ─────────────────────────────────────────
            Flickable {
                id: deskTab
                visible: Ui.studioTab === "desktop"
                anchors { fill: parent; topMargin: 78; leftMargin: 20; rightMargin: 12; bottomMargin: 14 }
                contentHeight: deskCol.implicitHeight + 20
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: deskCol
                    width: deskTab.width - 8
                    spacing: 6
                    Row {
                        spacing: 10; bottomPadding: 8
                        StudioButton { glyph: "󰐕"; text: "Add gadgets"; primary: true; onClicked: Ui.studioTab = "add" }
                        StudioButton { glyph: "󰕰"; text: "Tidy built-ins to their default spots"; onClicked: GadgetStore.tidy() }
                        StudioButton { glyph: Ui.gadgets ? "󰈈" : "󰈉"; text: Ui.gadgets ? "Hide all (Mod+G)" : "Show all"; onClicked: Ui.gadgets = !Ui.gadgets }
                    }
                    Repeater {
                        model: GadgetStore.model
                        delegate: Rectangle {
                            id: row
                            required property string uid
                            required property string type
                            readonly property var inst: { GadgetStore.rev; return GadgetStore.get(uid) }
                            readonly property var cat: GadgetStore.info(type)
                            width: deskCol.width; height: 54; radius: Theme.r(16)
                            color: Qt.rgba(1, 1, 1, rma.containsMouse ? 0.18 : 0.09)
                            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                            MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                            GlossOrb {
                                x: 10; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; halo: false
                                glyph: row.cat ? row.cat.glyph : "󰏬"; glyphSize: 16
                                color: row.type === "custom" && row.inst ? row.inst.spec.body.color : Theme.aqua
                                mouseArea.enabled: false
                            }
                            Column {
                                x: 58; anchors.verticalCenter: parent.verticalCenter
                                Label { text: GadgetStore.title(row.inst); size: 14; font.weight: Font.DemiBold }
                                Label {
                                    size: 11; color: row.inst && row.inst.spec && !row.inst.spec.trusted && GadgetStore.commandsOf(row.inst.spec).length ? Theme.sunGold : Theme.textDim
                                    text: (row.type === "custom" ? "Custom" : "Built in") + (row.inst ? "  ·  at " + row.inst.x + ", " + row.inst.y : "")
                                        + (row.inst && row.inst.spec && !row.inst.spec.trusted && GadgetStore.commandsOf(row.inst.spec).length ? "  ·  waiting for your OK" : "")
                                }
                            }
                            Row {
                                anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                StudioButton { visible: row.type === "custom"; glyph: "󰏫"; text: "Edit"; onClicked: { Ui.studioEdit = row.uid; Ui.studioTab = "edit" } }
                                StudioButton { glyph: "󰆏"; text: "Duplicate"; onClicked: GadgetStore.duplicate(row.uid) }
                                StudioButton { glyph: "󰈔"; text: "Export"; onClicked: { GadgetStore.exportGadget(row.uid); libRefresh.restart() } }
                                StudioButton { glyph: "󰆴"; text: "Remove"; danger: true; onClicked: GadgetStore.remove(row.uid) }
                            }
                        }
                    }
                }
            }
            Timer { id: libRefresh; interval: 600; onTriggered: GadgetStore.refreshLibrary() }

            // ── Editor ──────────────────────────────────────────────────
            Item {
                id: editTab
                visible: Ui.studioTab === "edit"
                anchors { fill: parent; topMargin: 78; leftMargin: 20; rightMargin: 20; bottomMargin: 16 }

                // nothing to edit
                Column {
                    visible: !win.canEdit
                    anchors.centerIn: parent
                    spacing: 14
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Build your own gadget"; display: true; size: 22; font.weight: Font.Bold }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; width: 460; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                        size: 13; color: Theme.textDim
                        text: "Pick a body and colour, fill its LCD with text, command output, meters and graphs, and give it keys that run commands. Built-in gadgets aren't editable, but any custom one is: right-click it on the desktop and choose Edit." }
                    StudioButton { anchors.horizontalCenter: parent.horizontalCenter; glyph: "󰏬"; text: "New custom gadget"; primary: true; onClicked: win.newCustom() }
                }

                // form
                Flickable {
                    id: form
                    visible: win.canEdit && win.draft !== null
                    anchors { left: parent.left; top: parent.top; bottom: saveBar.top; bottomMargin: 10 }
                    width: parent.width - 400
                    contentHeight: formCol.implicitHeight + 20
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: formCol
                        width: form.width - 14
                        spacing: 12

                        // untrusted: show what it would run
                        Rectangle {
                            visible: win.draft !== null && !win.draft.trusted && GadgetStore.commandsOf(win.draft).length > 0
                            width: parent.width; height: trustCol.implicitHeight + 24; radius: Theme.r(16)
                            color: Theme.alpha(Theme.sunGold, 0.20)
                            border.width: 1.5; border.color: Theme.sunGold
                            Column {
                                id: trustCol
                                x: 14; y: 12; width: parent.width - 28
                                spacing: 6
                                Label { text: "󰀦  This gadget came from a file and isn't running yet"; size: 14; font.weight: Font.Bold; color: Theme.sunGold }
                                Label { width: parent.width; wrapMode: Text.WordWrap; size: 12; color: Theme.text
                                    text: "It wants to run these shell commands as you. Only allow them if you understand and trust every one." }
                                Repeater {
                                    model: win.draft ? GadgetStore.commandsOf(win.draft) : []
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: trustCol.width; height: ct.implicitHeight + 12; radius: Theme.r(8)
                                        color: Qt.rgba(0, 0.05, 0.15, 0.55)
                                        Text { id: ct; x: 10; y: 6; width: parent.width - 20; text: "$ " + modelData; wrapMode: Text.WrapAnywhere
                                            color: "#D9F7FF"; font.family: "monospace"; font.pixelSize: 12 }
                                    }
                                }
                                Row {
                                    spacing: 8; topPadding: 4
                                    StudioButton { glyph: "󰄬"; text: "Allow and run"; primary: true
                                        onClicked: { win.mut(d => d.trusted = true); win.save() } }
                                    StudioButton { glyph: "󰆴"; text: "Remove it"; danger: true
                                        onClicked: { GadgetStore.remove(Ui.studioEdit); Ui.studioEdit = ""; Ui.studioTab = "desktop" } }
                                }
                            }
                        }

                        SectionLabel { text: "Name" }
                        AquaField { width: 320; text: win.draft ? win.draft.name : ""; placeholder: "My gadget"
                            onEdited: t => win.mut(d => d.name = t) }

                        SectionLabel { text: "Body" }
                        Row {
                            spacing: 8
                            Repeater {
                                model: [ { k: "pod", t: "Pod" }, { k: "capsule", t: "Capsule" }, { k: "pebble", t: "Pebble" }, { k: "rounded", t: "Slab" }, { k: "tv", t: "Monitor" }, { k: "dome", t: "Dome" } ]
                                delegate: Pill { required property var modelData; text: modelData.t
                                    on: win.draft && win.draft.body.kind === modelData.k
                                    onClicked: win.mut(d => d.body.kind = modelData.k) }
                            }
                            Item { width: 14; height: 1 }
                            Repeater {
                                model: [ { k: "s", t: "Small" }, { k: "m", t: "Medium" }, { k: "l", t: "Large" } ]
                                delegate: Pill { required property var modelData; text: modelData.t
                                    on: win.draft && win.draft.body.size === modelData.k
                                    onClicked: win.mut(d => d.body.size = modelData.k) }
                            }
                        }
                        Row {
                            spacing: 8
                            Repeater {
                                model: ["#00BFEA", "#1A73D0", "#3FE0C5", "#2BD47A", "#9BD94A", "#FFC23D", "#FF8A5C", "#FF6FA8", "#8F6BFF", "#CFEAFB", "#5B6B7F"]
                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property bool on: win.draft && win.draft.body.color.toUpperCase() === modelData
                                    width: 28; height: 28; radius: Theme.r(14)
                                    gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(modelData, 1.4) } GradientStop { position: 1; color: modelData } }
                                    border.width: on ? 3 : 1; border.color: on ? "white" : Qt.rgba(1, 1, 1, 0.5)
                                    scale: sma.containsMouse ? 1.15 : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutBack } }
                                    MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: win.mut(d => d.body.color = modelData) }
                                }
                            }
                            AquaField { width: 100; mono: true; prefix: "#"
                                text: win.draft ? win.draft.body.color.replace("#", "") : ""
                                onEdited: t => { if (/^[0-9a-fA-F]{6}$/.test(t)) win.mut(d => d.body.color = "#" + t.toUpperCase()) } }
                        }

                        SectionLabel { text: "Screen lines  ·  up to 6" }
                        Repeater {
                            // a count, not the lines themselves, so typing doesn't rebuild the rows
                            model: win.draft ? win.draft.lines.length : 0
                            delegate: Rectangle {
                                id: lr
                                required property int index
                                readonly property var l: win.draft && win.draft.lines[index] ? win.draft.lines[index] : ({ kind: "text", text: "", command: "", interval: 5, px: 1 })
                                width: formCol.width; height: lcol.implicitHeight + 20; radius: Theme.r(14)
                                color: Qt.rgba(1, 1, 1, 0.09)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                                Column {
                                    id: lcol
                                    x: 12; y: 10; width: parent.width - 24
                                    spacing: 8
                                    Row {
                                        spacing: 6
                                        Label { text: "Line " + (lr.index + 1); size: 12; font.weight: Font.Bold; width: 52; anchors.verticalCenter: parent.verticalCenter }
                                        Repeater {
                                            model: [ { k: "text", t: "Text" }, { k: "command", t: "Command output" }, { k: "meter", t: "Meter 0–100" }, { k: "graph", t: "Graph" } ]
                                            delegate: Pill { required property var modelData; text: modelData.t; on: lr.l.kind === modelData.k
                                                onClicked: win.mut(d => d.lines[lr.index].kind = modelData.k) }
                                        }
                                        Item { width: 6; height: 1 }
                                        Pill { visible: lr.l.kind === "text" || lr.l.kind === "command"; text: "Big"; on: lr.l.px === 2
                                            onClicked: win.mut(d => d.lines[lr.index].px = lr.l.px === 2 ? 1 : 2) }
                                    }
                                    Row {
                                        spacing: 8
                                        AquaField {
                                            width: lr.l.kind === "text" ? lcol.width - 96 : 150
                                            text: lr.l.text
                                            placeholder: lr.l.kind === "text" ? "What the screen says" : "Label (optional)"
                                            onEdited: t => win.mut(d => d.lines[lr.index].text = t)
                                        }
                                        AquaField {
                                            visible: lr.l.kind !== "text"
                                            width: lcol.width - 150 - 96 - 110 - 16
                                            mono: true; prefix: "$"
                                            text: lr.l.command
                                            placeholder: lr.l.kind === "meter" ? "prints a number 0–100" : lr.l.kind === "graph" ? "prints a number" : "date +%H:%M"
                                            onEdited: t => win.mut(d => d.lines[lr.index].command = t)
                                        }
                                        AquaField {
                                            visible: lr.l.kind !== "text"
                                            width: 110; prefix: "every"
                                            text: String(lr.l.interval)
                                            onEdited: t => { const n = Number(t); if (n >= 1) win.mut(d => d.lines[lr.index].interval = n) }
                                            Label { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "s"; size: 12; color: Theme.textDim }
                                        }
                                        Row {
                                            spacing: 4; anchors.verticalCenter: parent.verticalCenter
                                            MiniKey { glyph: "󰁝"; enabled: lr.index > 0
                                                onClicked: win.mut(d => { const x = d.lines.splice(lr.index, 1)[0]; d.lines.splice(lr.index - 1, 0, x) }) }
                                            MiniKey { glyph: "󰁅"; enabled: win.draft && lr.index < win.draft.lines.length - 1
                                                onClicked: win.mut(d => { const x = d.lines.splice(lr.index, 1)[0]; d.lines.splice(lr.index + 1, 0, x) }) }
                                            MiniKey { glyph: "󰅖"; danger: true; onClicked: win.mut(d => d.lines.splice(lr.index, 1)) }
                                        }
                                    }
                                }
                            }
                        }
                        StudioButton { visible: win.draft && win.draft.lines.length < 6; glyph: "󰐕"; text: "Add a line"
                            onClicked: win.mut(d => d.lines.push({ kind: "text", text: "", command: "", interval: 5, px: 1 })) }

                        SectionLabel { text: "Keys  ·  up to 4, each runs a command" }
                        Repeater {
                            model: win.draft ? win.draft.buttons.length : 0
                            delegate: Rectangle {
                                id: br
                                required property int index
                                readonly property var b: win.draft && win.draft.buttons[index] ? win.draft.buttons[index] : ({ glyph: "", label: "", command: "" })
                                width: formCol.width; height: bcol.implicitHeight + 20; radius: Theme.r(14)
                                color: Qt.rgba(1, 1, 1, 0.09)
                                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
                                Column {
                                    id: bcol
                                    x: 12; y: 10; width: parent.width - 24
                                    spacing: 8
                                    Row {
                                        spacing: 5
                                        Label { text: "Key " + (br.index + 1); size: 12; font.weight: Font.Bold; width: 52; anchors.verticalCenter: parent.verticalCenter }
                                        Repeater {
                                            model: ["󰐊", "󰏤", "󰒭", "󰒮", "󰑐", "󰐥", "󰌾", "󰈹", "󰉋", "󰆍", "󰒓", "󰖩", "󰕾", "󰃠", "󰋜", "󰄬", "󱐋", "󰖨"]
                                            delegate: MiniKey { required property string modelData; glyph: modelData; on: br.b.glyph === modelData
                                                onClicked: win.mut(d => d.buttons[br.index].glyph = modelData) }
                                        }
                                    }
                                    Row {
                                        spacing: 8
                                        AquaField { width: 150; text: br.b.label; placeholder: "Label (tooltip)"
                                            onEdited: t => win.mut(d => d.buttons[br.index].label = t) }
                                        AquaField { width: bcol.width - 150 - 8 - 40; mono: true; prefix: "$"; text: br.b.command
                                            placeholder: "playerctl play-pause"
                                            onEdited: t => win.mut(d => d.buttons[br.index].command = t) }
                                        MiniKey { anchors.verticalCenter: parent.verticalCenter; glyph: "󰅖"; danger: true
                                            onClicked: win.mut(d => d.buttons.splice(br.index, 1)) }
                                    }
                                }
                            }
                        }
                        StudioButton { visible: win.draft && win.draft.buttons.length < 4; glyph: "󰐕"; text: "Add a key"
                            onClicked: win.mut(d => d.buttons.push({ glyph: "󰐊", label: "", command: "" })) }

                        SectionLabel { text: "Status LED" }
                        Row {
                            spacing: 8
                            AquaField { width: formCol.width - 220 - 16 - 140; mono: true; prefix: "$"
                                text: win.draft ? win.draft.led.command : ""
                                placeholder: "lit while this succeeds, e.g. pgrep -x steam"
                                onEdited: t => win.mut(d => d.led.command = t) }
                            AquaField { width: 220; text: win.draft ? win.draft.led.match : ""
                                placeholder: "…or while output contains"
                                onEdited: t => win.mut(d => d.led.match = t) }
                            Repeater {
                                model: ["#5CFF6A", "#FFC23D", "#FF5C5C", "#4FD8FF"]
                                delegate: Rectangle {
                                    required property string modelData
                                    readonly property bool on: win.draft && win.draft.led.color.toUpperCase() === modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 26; height: 26; radius: Theme.r(13); color: modelData
                                    border.width: on ? 3 : 1; border.color: on ? "white" : Qt.rgba(1, 1, 1, 0.4)
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.mut(d => d.led.color = modelData) }
                                }
                            }
                        }
                    }
                }

                // preview
                Rectangle {
                    id: stagePv
                    visible: win.canEdit && win.draft !== null
                    anchors { right: parent.right; top: parent.top; bottom: saveBar.top; bottomMargin: 10 }
                    width: 380; radius: Theme.r(22)
                    clip: true
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#7FD8FF" }
                        GradientStop { position: 0.55; color: "#2E9BE6" }
                        GradientStop { position: 0.56; color: "#1E7FCC" }
                        GradientStop { position: 1; color: "#0B4E94" }
                    }
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.5)
                    Label { x: 16; y: 12; text: "PREVIEW"; size: 10; font.weight: Font.Bold; font.letterSpacing: 2; color: Theme.alpha(Theme.text, 0.8) }
                    Label { x: 16; anchors.bottom: parent.bottom; anchors.bottomMargin: 12; width: parent.width - 32; wrapMode: Text.WordWrap
                        size: 11; color: Theme.alpha(Theme.text, 0.8)
                        text: "Commands don't run here: lines show sample values. Save to see it live on the desktop." }
                    Item {
                        id: pvBox
                        anchors.fill: parent; anchors.margins: 18; anchors.topMargin: 34; anchors.bottomMargin: 54
                        CustomGadget {
                            id: pvg
                            preview: true
                            spec: win.draft
                            readonly property real k: Math.min(1, pvBox.width / width, pvBox.height / height)
                            scale: k
                            x: (pvBox.width - width) / 2; y: (pvBox.height - height) / 2
                        }
                    }
                }

                // save bar
                Row {
                    id: saveBar
                    visible: win.canEdit && win.draft !== null
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    spacing: 10
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: win.dirty; text: "Unsaved changes"; size: 12; color: Theme.sunGold }
                    StudioButton { glyph: "󰆴"; text: "Remove from desktop"
                        onClicked: { const u = Ui.studioEdit; Ui.studioEdit = ""; GadgetStore.remove(u) } }
                    StudioButton { glyph: "󰈔"; text: "Export JSON"; onClicked: { if (win.dirty) win.save(); GadgetStore.exportGadget(Ui.studioEdit); libRefresh.restart() } }
                    StudioButton { glyph: "󰕌"; text: "Revert"; enabled: win.dirty; onClicked: win.load() }
                    StudioButton { glyph: "󰆓"; text: "Save to desktop"; primary: true; enabled: win.dirty; onClicked: win.save() }
                }
            }

            // ── import review sheet ─────────────────────────────────────
            Rectangle {
                anchors.fill: parent
                radius: Theme.r(22)
                visible: win.pending !== null
                color: Qt.rgba(0, 0.05, 0.15, 0.6)
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors.centerIn: parent
                    width: 620; height: sheet.implicitHeight + 40; radius: Theme.r(22)
                    gradient: Gradient {
                        GradientStop { position: 0; color: Theme.mix(Theme.ocean, "#FFFFFF", 0.15) }
                        GradientStop { position: 1; color: Theme.deep }
                    }
                    border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.6)
                    Column {
                        id: sheet
                        x: 22; y: 20; width: parent.width - 44
                        spacing: 10
                        Label { text: "Add \u201c" + (win.pending ? win.pending.title : "") + "\u201d?"; display: true; size: 19; font.weight: Font.Bold }
                        Label { width: parent.width; wrapMode: Text.WordWrap; size: 13
                            text: "This gadget runs shell commands as you. Read them before allowing it. You can also add it switched off and review it later in the editor." }
                        Repeater {
                            model: win.pending ? win.pending.commands : []
                            delegate: Rectangle {
                                required property string modelData
                                width: sheet.width; height: pc.implicitHeight + 12; radius: Theme.r(8)
                                color: Qt.rgba(0, 0.05, 0.15, 0.6)
                                Text { id: pc; x: 10; y: 6; width: parent.width - 20; text: "$ " + modelData; wrapMode: Text.WrapAnywhere
                                    color: "#D9F7FF"; font.family: "monospace"; font.pixelSize: 12 }
                            }
                        }
                        Row {
                            spacing: 10; topPadding: 6
                            StudioButton { glyph: "󰄬"; text: "Add and allow"; primary: true
                                onClicked: { GadgetStore.addParsed(win.pending, undefined, undefined, true); win.pending = null } }
                            StudioButton { glyph: "󰐕"; text: "Add, don't run yet"
                                onClicked: { GadgetStore.addParsed(win.pending, undefined, undefined, false); win.pending = null } }
                            StudioButton { glyph: "󰅖"; text: "Cancel"; onClicked: win.pending = null }
                        }
                    }
                }
            }
        }
    }
}
