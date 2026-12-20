import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import qs.settings
import "../../services/ShortcutActions.js" as A

// Settings › Shortcuts: every keyboard shortcut, AQUA's and niri's, from
// ~/.config/niri/shortcuts.kdl. Click one to change it; Add makes a new one.
// Every save is checked by niri first, and niri reloads the file itself.
ColumnLayout {
    id: page
    spacing: 18
    Component.onCompleted: Shortcuts.load()

    property string filter: ""
    // the editor: which shortcut (-1, -1 = a new one), and its fields
    property bool editing: false
    property int eg: -1
    property int ei: -1
    property string eTitle: ""
    property string eKind: "aqua"         // aqua | niri | app | command | other
    property int eAqua: 0
    property string eNiri: "close-window"
    property string eArg: ""
    property string eApp: ""
    property string eCommand: ""
    property string eGroup: "My shortcuts"
    property bool eSuper: true
    property bool eCtrl: false
    property bool eAlt: false
    property bool eShift: false
    property string eKey: ""
    property bool eLocked: false
    property bool eDisabled: false
    property var eProps: []
    property string eNote: ""
    property string eOrigAction: ""
    property string eOrigCommand: ""
    property string eSearch: ""
    property bool eConfirmRemove: false

    readonly property string eKeys: (eSuper ? "Mod+" : "") + (eCtrl ? "Ctrl+" : "") + (eAlt ? "Alt+" : "") + (eShift ? "Shift+" : "") + eKey
    readonly property string eAction: {
        if (eKind === "aqua") return A.aquaAction(A.aqua[eAqua])
        if (eKind === "niri") return A.niriAction(eNiri, eArg)
        if (eKind === "app") return eApp ? A.appAction(eApp) : ""
        if (eKind === "command") return eCommand === eOrigCommand && eOrigAction ? eOrigAction : (eCommand.trim() ? A.commandAction(eCommand) : "")
        return eOrigAction
    }
    readonly property var eOwner: { Shortcuts.revision; return eKey ? Shortcuts.owner(eKeys, eg, ei) : null }

    function cap(s) { return s ? s.charAt(0).toUpperCase() + s.slice(1) : s }

    function openNew() {
        eg = -1; ei = -1; eTitle = ""; eKind = "aqua"; eAqua = 0; eNiri = "close-window"; eArg = ""; eApp = ""; eCommand = ""
        eGroup = "My shortcuts"; eSuper = true; eCtrl = false; eAlt = false; eShift = false; eKey = ""
        eLocked = false; eDisabled = false; eProps = []; eNote = ""; eOrigAction = ""; eOrigCommand = ""; eSearch = ""
        eConfirmRemove = false; editing = true; Shortcuts.error = ""; Shortcuts.notice = ""
    }
    function openEdit(g, i) {
        const b = Shortcuts.groups[g].binds[i]
        eg = g; ei = i; eTitle = b.title || ""; eGroup = Shortcuts.groups[g].name || ""
        eDisabled = !!b.disabled; eNote = b.note || ""; eOrigAction = b.action; eSearch = ""; eConfirmRemove = false
        eLocked = (b.props || []).some(p => p[0] === "allow-when-locked" && p[1] === "true")
        eProps = (b.props || []).filter(p => p[0] !== "allow-when-locked")
        // keys
        const parts = b.keys.split("+")
        eKey = parts.pop() || ""
        const mods = parts.map(p => p.toLowerCase())
        eSuper = mods.some(m => m === "mod" || m === "super" || m === "win")
        eCtrl = mods.some(m => m === "ctrl" || m === "control")
        eAlt = mods.indexOf("alt") >= 0
        eShift = mods.indexOf("shift") >= 0
        // what it does
        const p = A.parse(b.action)
        eKind = p.kind
        eOrigCommand = ""
        if (p.kind === "aqua") { if (p.index !== undefined) eAqua = p.index; else eKind = "other" }
        else if (p.kind === "niri") { if (p.entry) { eNiri = p.id; eArg = p.arg !== undefined ? p.arg : "" } else eKind = "other" }
        else if (p.kind === "app") eApp = p.app
        else if (p.kind === "command") { eCommand = p.command; eOrigCommand = p.command }
        editing = true; Shortcuts.error = ""; Shortcuts.notice = ""
    }
    function closeEditor() { editing = false; eg = -1; ei = -1 }
    function saveEditor() {
        if (!eKey) { Shortcuts.error = "Press the keys for this shortcut first"; return }
        if (!eAction) { Shortcuts.error = "Choose what the shortcut does"; return }
        if (eOwner && eOwner.g < 0) { Shortcuts.error = eKeys + " is also set in " + eOwner.bind.file + "; change it there"; return }
        const props = eProps.slice()
        if (eLocked) props.push(["allow-when-locked", "true"])
        const bind = { keys: eKeys, title: eTitle.trim(), props: props, action: eAction, disabled: eDisabled, note: eNote }
        if (Shortcuts.put(bind, eGroup || "My shortcuts", eg, ei, !!eOwner)) closeEditor()
    }

    // ---- header ----
    SettingsSection {
        title: "Keyboard shortcuts"
        description: "Every shortcut, AQUA's and niri's, lives in one file: " + (Shortcuts.file ? Shortcuts.file.replace(Quickshell.env("HOME"), "~") : "~/.config/niri/shortcuts.kdl")
                     + ". Click one to change it. niri checks each change before it's saved, and it works straight away."
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            AquaField {
                Layout.fillWidth: true
                placeholder: "Search shortcuts: keys, names, actions"
                onEdited: t => page.filter = t.trim().toLowerCase()
            }
            Pill { text: "Add shortcut"; on: page.editing && page.eg < 0; onClicked: page.openNew() }
            Pill { text: "Open file"; onClicked: Shortcuts.openFile() }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                size: 12
                text: Shortcuts.saving ? "Saving…" : Shortcuts.loading && !Shortcuts.groups.length ? "Loading…"
                      : Shortcuts.error ? Shortcuts.error : Shortcuts.notice
                color: Shortcuts.error && !Shortcuts.saving ? Theme.coral : Theme.mint
            }
            Pill {
                id: resetPill
                visible: Shortcuts.hasDefaults
                property bool armed: false
                text: armed ? "Really reset?" : "Reset to AQUA's"
                on: armed
                onClicked: { if (armed) { armed = false; Shortcuts.reset() } else { armed = true; disarm.restart() } }
                Timer { id: disarm; interval: 4000; onTriggered: resetPill.armed = false }
            }
        }
    }

    // a new shortcut's editor sits at the top
    Loader {
        Layout.fillWidth: true
        active: page.editing && page.eg < 0
        visible: active
        sourceComponent: editorComp
    }

    // ---- the shortcuts, by group ----
    Repeater {
        model: Shortcuts.groups
        SettingsSection {
            id: grp
            required property var modelData
            required property int index
            readonly property var shown: modelData.binds.map((b, i) => i).filter(i => page.matches(modelData.binds[i]))
            visible: shown.length > 0
            title: page.cap(modelData.name || "Shortcuts")
            Repeater {
                model: grp.shown
                ColumnLayout {
                    id: entry
                    required property var modelData
                    readonly property int bi: modelData
                    readonly property var bind: grp.modelData.binds[bi]
                    readonly property bool open: page.editing && page.eg === grp.index && page.ei === bi
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: rowLay.implicitHeight + 14
                        radius: Theme.r(12)
                        color: entry.open ? Theme.alpha(Theme.aqua, 0.18) : rowMa.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                        border.width: entry.open ? 1 : 0; border.color: Theme.alpha(Theme.aqua, 0.6)
                        opacity: entry.bind.disabled ? 0.5 : 1
                        RowLayout {
                            id: rowLay
                            x: 10; y: 7; width: parent.width - 20
                            spacing: 12
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Label { text: Shortcuts.name(entry.bind); size: 13; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                                Label {
                                    readonly property string what: Shortcuts.describe(entry.bind.action)
                                    visible: text !== ""
                                    text: (entry.bind.disabled ? "Switched off" : "") + (entry.bind.title && what !== entry.bind.title ? (entry.bind.disabled ? " · " : "") + what : "")
                                    size: 11; color: Theme.textDim; Layout.fillWidth: true; elide: Text.ElideRight
                                }
                            }
                            KeyCaps { keys: entry.bind.keys }
                        }
                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: entry.open ? page.closeEditor() : page.openEdit(grp.index, entry.bi)
                        }
                    }
                    Loader {
                        Layout.fillWidth: true
                        active: entry.open
                        visible: active
                        sourceComponent: editorComp
                    }
                }
            }
        }
    }

    // shortcuts set somewhere else (another binds block), shown so clashes make sense
    SettingsSection {
        visible: Shortcuts.elsewhere.length > 0
        title: "Set elsewhere"
        description: "These are in another niri file, so they're shown but not changed here."
        Repeater {
            model: Shortcuts.elsewhere
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 12
                Label { text: Shortcuts.name(modelData) + "  ·  " + modelData.file; size: 12; Layout.fillWidth: true; elide: Text.ElideRight }
                KeyCaps { keys: modelData.keys }
            }
        }
    }

    function matches(b) {
        if (!filter) return true
        const hay = (b.keys + " " + A.keyParts(b.keys).join(" ") + " " + Shortcuts.name(b) + " " + Shortcuts.describe(b.action) + " " + b.action).toLowerCase()
        return filter.split(/\s+/).every(w => hay.indexOf(w) >= 0)
    }

    // ---- keycaps: little glass keys ----
    component KeyCaps: Row {
        property string keys: ""
        spacing: 4
        Repeater {
            model: A.keyParts(parent.keys)
            Rectangle {
                required property string modelData
                width: Math.max(26, capText.implicitWidth + 14); height: 24; radius: Theme.r(7)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.55) * Theme.glassGloss) }
                    GradientStop { position: 1; color: Qt.rgba(0.7, 0.88, 1, 0.22) }
                }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.7)
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 } height: 3; radius: Theme.r(2); color: Qt.rgba(0, 0.2, 0.4, 0.25) }
                Label { id: capText; anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: parent.modelData; size: 11; font.weight: Font.DemiBold }
            }
        }
    }

    // ---- the editor ----
    Component {
        id: editorComp
        Rectangle {
            id: ed
            implicitHeight: edLay.implicitHeight + 28
            radius: Theme.r(16)
            color: Qt.rgba(0.02, 0.18, 0.34, 0.45)
            border.width: 1; border.color: Theme.alpha(Theme.aqua, 0.7)
            ColumnLayout {
                id: edLay
                x: 14; y: 14; width: parent.width - 28
                spacing: 12

                // keys
                Label { text: "Keys"; size: 12; color: Theme.textDim }
                RowLayout {
                    spacing: 8
                    Pill { text: "Super"; on: page.eSuper; onClicked: page.eSuper = !page.eSuper }
                    Pill { text: "Ctrl"; on: page.eCtrl; onClicked: page.eCtrl = !page.eCtrl }
                    Pill { text: "Alt"; on: page.eAlt; onClicked: page.eAlt = !page.eAlt }
                    Pill { text: "Shift"; on: page.eShift; onClicked: page.eShift = !page.eShift }
                    Label { text: "+"; size: 14 }
                    Rectangle {
                        id: capture
                        implicitWidth: Math.max(150, capLabel.implicitWidth + 24); implicitHeight: 32; radius: Theme.r(10)
                        color: capture.activeFocus ? Theme.alpha(Theme.aqua, 0.35) : Qt.rgba(1, 1, 1, 0.14)
                        border.width: capture.activeFocus ? 2 : 1; border.color: capture.activeFocus ? Theme.aqua : Qt.rgba(1, 1, 1, 0.45)
                        activeFocusOnTab: true
                        Label {
                            id: capLabel
                            anchors.centerIn: parent
                            text: capture.activeFocus ? (page.eKey ? A.keyParts(page.eKey).join("") + "  ·  press another" : "Press a key…")
                                                      : (page.eKey ? A.keyParts(page.eKey).join("") : "Click, then press a key")
                            size: 12
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: capture.forceActiveFocus() }
                        Keys.onPressed: e => {
                            const k = A.keyName(e.key)
                            if (!k) return
                            page.eKey = k
                            // whatever modifiers came with it (niri keeps most Super combos for itself,
                            // so Super is usually set with its button instead)
                            if (e.modifiers & Qt.MetaModifier) page.eSuper = true
                            if (e.modifiers & Qt.ControlModifier) page.eCtrl = true
                            if (e.modifiers & Qt.AltModifier) page.eAlt = true
                            if (e.modifiers & Qt.ShiftModifier) page.eShift = true
                            e.accepted = true
                        }
                    }
                    Item { Layout.fillWidth: true }
                }
                Label {
                    visible: !!page.eKey
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    size: 12
                    color: page.eOwner ? Theme.coral : Theme.mint
                    text: !page.eOwner ? A.keyParts(page.eKeys).join(" + ") + " is free."
                        : page.eOwner.g < 0 ? A.keyParts(page.eKeys).join(" + ") + " is set in " + page.eOwner.bind.file + " (" + Shortcuts.name(page.eOwner.bind) + "); change it there."
                        : A.keyParts(page.eKeys).join(" + ") + " is used for \u201c" + Shortcuts.name(page.eOwner.bind) + "\u201d. Saving moves the keys here and removes that one."
                }

                // what it does
                Label { text: "Does"; size: 12; color: Theme.textDim }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [{ v: "aqua", t: "AQUA" }, { v: "niri", t: "Windows & workspaces" }, { v: "app", t: "Open an app" }, { v: "command", t: "Run a command" }]
                        Pill { required property var modelData; text: modelData.t; on: page.eKind === modelData.v; onClicked: { page.eKind = modelData.v; page.eSearch = "" } }
                    }
                    Pill { visible: page.eKind === "other"; text: "As written in the file"; on: true }
                }
                // AQUA
                Flow {
                    visible: page.eKind === "aqua"
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: A.aqua
                        Pill { required property var modelData; required property int index; text: modelData.t; on: page.eAqua === index; onClicked: page.eAqua = index }
                    }
                }
                // niri / apps: a searchable list
                AquaField {
                    visible: page.eKind === "niri" || page.eKind === "app"
                    Layout.fillWidth: true
                    placeholder: page.eKind === "app" ? "Search apps" : "Search actions"
                    text: page.eSearch
                    onEdited: t => page.eSearch = t
                }
                Rectangle {
                    visible: page.eKind === "niri" || page.eKind === "app"
                    Layout.fillWidth: true
                    implicitHeight: 190; radius: Theme.r(12)
                    color: Qt.rgba(1, 1, 1, 0.08); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
                    clip: true
                    ListView {
                        id: pickList
                        anchors.fill: parent; anchors.margins: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: {
                            const q = page.eSearch.trim().toLowerCase()
                            if (page.eKind === "niri")
                                return A.niri.filter(a => !q || (a.t + " " + a.cat + " " + a.id).toLowerCase().indexOf(q) >= 0)
                            if (page.eKind === "app")
                                return Apps.all.filter(e => !e.noDisplay && (!q || (e.name + " " + e.id).toLowerCase().indexOf(q) >= 0))
                                               .slice().sort((x, y) => x.name.localeCompare(y.name)).slice(0, 80)
                            return []
                        }
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool picked: page.eKind === "niri" ? page.eNiri === modelData.id : page.eApp === modelData.id
                            width: pickList.width; height: 30; radius: Theme.r(8)
                            color: picked ? Theme.alpha(Theme.aqua, 0.4) : pickMa.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                            Label {
                                x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20; elide: Text.ElideRight
                                text: page.eKind === "niri" ? modelData.cat + "  ·  " + modelData.t + (modelData.arg ? "…" : "") : modelData.name
                                size: 12
                            }
                            MouseArea {
                                id: pickMa
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (page.eKind === "niri") { page.eNiri = modelData.id; page.eArg = modelData.def || "" }
                                    else page.eApp = modelData.id
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    visible: page.eKind === "niri" && !!A.niriById[page.eNiri] && !!A.niriById[page.eNiri].arg
                    spacing: 8
                    Label { text: A.niriById[page.eNiri] && A.niriById[page.eNiri].arg === "int" ? "Workspace" : "Amount (like +10%, -10% or 50%)"; size: 12 }
                    AquaField { Layout.preferredWidth: 120; text: page.eArg; onEdited: t => page.eArg = t }
                }
                // command
                AquaField {
                    visible: page.eKind === "command"
                    Layout.fillWidth: true
                    mono: true
                    prefix: "$"
                    placeholder: "notify-send 'Hello'"
                    text: page.eCommand
                    onEdited: t => page.eCommand = t
                }
                Label {
                    visible: page.eKind === "other"
                    Layout.fillWidth: true; wrapMode: Text.WrapAnywhere
                    text: page.eOrigAction; size: 11; font.family: "JetBrainsMono Nerd Font"; color: Theme.textDim
                }
                Label {
                    visible: !!page.eAction
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "\u2192 " + Shortcuts.describe(page.eAction)
                    size: 12; color: Theme.mint
                }

                // name, group, options
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Label { text: "Name (optional; also shows in niri's Super+Shift+/ list)"; size: 12; color: Theme.textDim }
                        AquaField { Layout.fillWidth: true; text: page.eTitle; placeholder: page.eAction ? Shortcuts.describe(page.eAction) : ""; onEdited: t => page.eTitle = t }
                    }
                }
                Label { text: "Group"; size: 12; color: Theme.textDim }
                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: {
                            const names = Shortcuts.groups.map(g => g.name).filter(n => n)
                            if (names.indexOf("My shortcuts") < 0) names.push("My shortcuts")
                            return names
                        }
                        Pill { required property string modelData; text: page.cap(modelData.replace(/\s*\(.*$/, "")); on: page.eGroup === modelData; onClicked: page.eGroup = modelData }
                    }
                }
                RowLayout {
                    spacing: 10
                    AquaSwitch { checked: page.eLocked; onToggled: page.eLocked = !checked }
                    Label { text: "Works on the lock screen too"; size: 12 }
                    Item { width: 16 }
                    AquaSwitch { checked: !page.eDisabled; onToggled: page.eDisabled = checked }
                    Label { text: page.eDisabled ? "Switched off" : "On"; size: 12 }
                }

                // buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Pill {
                        visible: page.eg >= 0
                        text: page.eConfirmRemove ? "Really remove?" : "Remove"
                        on: page.eConfirmRemove
                        onClicked: {
                            if (page.eConfirmRemove) { const g = page.eg, i = page.ei; page.closeEditor(); Shortcuts.remove(g, i) }
                            else page.eConfirmRemove = true
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Pill { text: "Cancel"; onClicked: page.closeEditor() }
                    Pill { text: page.eOwner && page.eOwner.g >= 0 ? "Save and take the keys" : "Save"; on: true; onClicked: page.saveEditor() }
                }
            }
            Component.onCompleted: if (page.eg < 0) capture.forceActiveFocus()
        }
    }
}
