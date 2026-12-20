import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.services
import qs.components
import "Pages.js" as Pages

// AQUA Settings: a floating glass window with every setting in one place.
// Its structure is ported from noctalia-shell's settings panel
// (Modules/Panels/Settings, MIT, Copyright (c) 2025 noctalia-dev):
// a sidebar of pages, search that jumps straight to a setting and makes it
// glow, sub-tabs, Esc to close, Ctrl+Tab to move between pages.
// Open it: the gear in the control center, Mod+Comma, or
// `qs -c aqua ipc call aqua settings <page>`.
Scope {
    Loader {
        active: Ui.settings
        sourceComponent: FloatingWindow {
            id: win
            title: "AQUA Settings"
            visible: true
            color: "transparent"
            implicitWidth: 1000
            implicitHeight: 740
            minimumSize: Qt.size(820, 560)
            onClosed: Ui.settings = false

            property string pageId: Ui.settingsPage || "general"
            property int sub: Ui.settingsSub
            property string pendingKey: ""
            readonly property var page: Pages.page(pageId)
            property string query: ""
            readonly property var results: Pages.search(query)

            function go(id, subIndex, key) {
                const same = id === pageId
                pageId = id
                sub = subIndex || 0
                if (same && content.item && content.item.sub !== undefined) content.item.sub = sub
                pendingKey = key || ""
                if (same) Qt.callLater(highlight)
                else flick.contentY = 0
            }
            // find the row with this key in the open page, scroll to it, light it up
            function findRow(item, key) {
                if (!item) return null
                if (item.isSettingRow === true && item.key === key && item.visible) return item
                for (let i = 0; i < item.children.length; i++) {
                    const r = findRow(item.children[i], key)
                    if (r) return r
                }
                return null
            }
            function highlight() {
                if (!pendingKey || !content.item) return
                const r = findRow(content.item, pendingKey)
                pendingKey = ""
                if (!r) return
                const y = r.mapToItem(flick.contentItem, 0, 0).y
                flick.contentY = Math.max(0, Math.min(y - 60, flick.contentHeight - flick.height))
                r.flash()
            }
            function step(d) {
                let i = Pages.pages.findIndex(p => p.id === pageId)
                i = (i + d + Pages.pages.length) % Pages.pages.length
                go(Pages.pages[i].id, 0)
            }
            Connections {
                target: Ui
                function onSettingsPageChanged() { if (Ui.settingsPage) win.go(Ui.settingsPage, Ui.settingsSub, Ui.settingsKey) }
                function onSettingsSubChanged() { if (Ui.settingsPage === win.pageId) win.go(Ui.settingsPage, Ui.settingsSub, Ui.settingsKey) }
            }
            Component.onCompleted: { pendingKey = Ui.settingsKey }

            Shortcut { sequence: "Escape"; onActivated: { if (win.query) { win.query = ""; search.text = "" } else Ui.settings = false } }
            Shortcut { sequence: "Ctrl+F"; onActivated: search.focusInput() }
            Shortcut { sequence: "Ctrl+Tab"; onActivated: win.step(1) }
            Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: win.step(-1) }
            Shortcut { sequence: "Ctrl+Backtab"; onActivated: win.step(-1) }

            // ── glass body ──────────────────────────────────────────────
            Rectangle {
                anchors.fill: parent
                radius: Theme.r(22)
                gradient: Gradient {
                    GradientStop { position: 0; color: Theme.alpha(Theme.deep, 0.78) }
                    GradientStop { position: 0.5; color: Theme.alpha(Theme.ocean, 0.60) }
                    GradientStop { position: 1; color: Theme.alpha(Theme.deep, 0.86) }
                }
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.45)
                Rectangle {
                    x: 1; y: 1; width: parent.width - 2; height: 80; radius: Theme.r(21)
                    gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, (0.28) * Theme.glassGloss) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, (0) * Theme.glassGloss) } }
                }
            }

            // ── sidebar ─────────────────────────────────────────────────
            Rectangle {
                id: sidebar
                x: 12; y: 12; width: 236; height: parent.height - 24
                radius: Theme.r(18)
                color: Qt.rgba(0, 0.05, 0.18, 0.28)
                border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.16)

                Row {
                    x: 14; y: 14; spacing: 10
                    GlossOrb { width: 38; height: 38; glyph: "󰒓"; glyphSize: 18; halo: false; mouseArea.enabled: false }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { text: "Settings"; display: true; size: 20; font.weight: Font.Black }
                        Label { text: "AQUA"; size: 10; color: Theme.textDim; font.letterSpacing: 3 }
                    }
                }
                AquaField {
                    id: search
                    x: 12; y: 66; width: parent.width - 24
                    prefix: "󰍉"
                    placeholder: "Search settings"
                    onEdited: t => win.query = t
                    onAccepted: if (win.results.length) { const r = win.results[0]; win.go(r.page, r.sub, r.key) }
                }
                // results, while searching
                Column {
                    visible: win.query !== ""
                    x: 8; y: 108; width: parent.width - 16
                    spacing: 2
                    Label { visible: win.results.length === 0; leftPadding: 8; topPadding: 6; text: "Nothing matches"; size: 12; color: Theme.textDim }
                    Repeater {
                        model: win.results
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width; height: 44; radius: Theme.r(12)
                            color: rma.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : "transparent"
                            Column {
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                Label { text: modelData.label; size: 13; font.weight: Font.DemiBold }
                                Label {
                                    readonly property var p: Pages.page(modelData.page)
                                    text: p.t + (p.subs ? " › " + p.subs[modelData.sub] : "")
                                    size: 10; color: Theme.textDim
                                }
                            }
                            MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("toggle", 0.4); win.go(modelData.page, modelData.sub, modelData.key) } }
                        }
                    }
                }
                // pages
                Column {
                    visible: win.query === ""
                    x: 8; y: 110; width: parent.width - 16
                    spacing: 3
                    Repeater {
                        model: Pages.pages
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool on: win.pageId === modelData.id
                            width: parent.width; height: 42; radius: Theme.r(14)
                            gradient: Gradient {
                                GradientStop { position: 0; color: on ? Qt.lighter(Theme.aqua, 1.25) : Qt.rgba(1, 1, 1, pma.containsMouse ? 0.16 : 0) }
                                GradientStop { position: 1; color: on ? Theme.ocean : Qt.rgba(1, 1, 1, pma.containsMouse ? 0.06 : 0) }
                            }
                            border.width: on ? 1 : 0; border.color: Qt.rgba(1, 1, 1, 0.8)
                            Rectangle {   // gloss on the selected page
                                visible: parent.on
                                x: 3; y: 2; width: parent.width - 6; height: parent.height * 0.45; radius: Theme.r(12)
                                color: Qt.rgba(1, 1, 1, 0.25)
                            }
                            Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData.g; size: 17 }
                            Label { x: 44; anchors.verticalCenter: parent.verticalCenter; text: modelData.t; size: 14; font.weight: on ? Font.Bold : Font.Normal }
                            MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Sound.play("toggle", 0.4); win.go(modelData.id, 0) } }
                        }
                    }
                }
            }

            // ── content ─────────────────────────────────────────────────
            Item {
                id: pane
                anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom
                          leftMargin: 22; rightMargin: 18; topMargin: 18; bottomMargin: 12 }
                RowLayout {
                    id: head
                    width: parent.width
                    spacing: 12
                    Glyph { text: win.page.g; size: 24 }
                    Label { text: win.page.t; display: true; size: 24; font.weight: Font.Black; Layout.fillWidth: true }
                    GlossOrb {
                        Layout.preferredWidth: 30; Layout.preferredHeight: 30
                        glyph: "󰅖"; glyphSize: 14; halo: false
                        color: Theme.coral; color2: Qt.darker(Theme.coral, 1.5)
                        onClicked: Ui.settings = false
                    }
                }
                SubTabs {
                    id: subs
                    visible: win.page.subs !== undefined
                    y: head.height + 12
                    tabs: win.page.subs || []
                    current: win.sub
                    onCurrentChanged: if (current !== win.sub) { win.sub = current; if (content.item) content.item.sub = current; flick.contentY = 0 }
                }
                Flickable {
                    id: flick
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom
                              topMargin: subs.visible ? subs.y + subs.height + 14 : head.height + 14 }
                    contentHeight: content.height + 24
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Loader {
                        id: content
                        width: flick.width - 10
                        source: win.page.file
                        onLoaded: {
                            if (item.sub !== undefined) item.sub = win.sub
                            item.opacity = 0; fadeIn.target = item; fadeIn.restart()
                            Qt.callLater(win.highlight)
                        }
                        NumberAnimation { id: fadeIn; property: "opacity"; to: 1; duration: Theme.normal }
                    }
                }
            }
        }
    }
}
