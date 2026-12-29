import QtQuick
import QtQuick.Layouts
import qs.core
import qs.services
import qs.components
import qs.settings

// Mouse, touchpad and keyboard: niri's input options (services/NiriOptions).
ColumnLayout {
    id: tab
    property int sub: 0
    spacing: 18

    component Speed: ValueSlider {
        width: 300; from: -1; to: 1; step: 0.05; glyph: "󰓅"
        format: v => Math.abs(v) < 0.01 ? "Normal" : (v > 0 ? "+" : "−") + Math.round(Math.abs(v) * 100) + "%"
    }
    component Scroll: ValueSlider { width: 300; from: 0.25; to: 3; step: 0.05; glyph: "󱕐"; fill: Theme.mint }

    // ── mouse ───────────────────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 0
        title: "Mouse and windows"
        NiriRow { id: ffm; key: "focusFollows"; label: "Focus follows the mouse"
            about: ({ off: "Click a window to use it.", visible: "Pointing at a window is enough to use it, no click needed. Windows partly off the screen wait for a click, so nothing slides away under the pointer.",
                      any: "Pointing at a window is enough to use it, no click needed. The desktop slides over to windows that are partly off the screen." })[value] || ""
            Choice { options: [{ v: "off", t: "Off" }, { v: "visible", t: "Windows in view" }, { v: "any", t: "Any window" }]; value: ffm.value; onPicked: v => ffm.set(v) } }
        NiriSwitch { key: "warpPointer"; label: "Bring the pointer along"; about: "When you switch windows with the keyboard, the pointer jumps to the new one." }
        NiriSwitch { key: "middlePaste"; label: "Paste with the middle button"; about: "Select text, then click the mouse wheel to paste it. Apps notice when they next start." }
    }
    SettingsSection {
        visible: tab.sub === 0
        title: "Mouse"
        NiriRow { id: ms; key: "mouseSpeed"; label: "Pointer speed"
            Speed { value: ms.value || 0; onMoved: v => ms.set(v) } }
        NiriSwitch { key: "mouseAccel"; label: "Pointer acceleration"; about: "Moving the mouse faster takes the pointer further. Many people switch it off for games." }
        NiriRow { id: mw; key: "mouseScroll"; label: "Scrolling speed"
            Scroll { value: mw.value || 1; onMoved: v => mw.set(v) } }
        NiriSwitch { key: "mouseNatural"; label: "Natural scrolling"; about: "The page follows your finger, like on a phone." }
        NiriSwitch { key: "mouseLeft"; label: "Left-handed"; about: "Swaps the left and right buttons." }
        NiriSwitch { key: "mouseMiddle"; label: "Middle click with both buttons"; about: "Press left and right together. Handy for a mouse without a wheel button." }
    }
    SettingsSection {
        visible: tab.sub === 0
        title: "Pointer"
        NiriSwitch { key: "hideTyping"; label: "Hide it while typing"; about: "Some games run through Wine don't like this one." }
        NiriRow { id: hi; key: "hideIdle"; label: "Hide it when it's still"
            Choice { options: [{ v: 0, t: "Never" }, { v: 3, t: "3 s" }, { v: 8, t: "8 s" }, { v: 30, t: "30 s" }]; value: hi.value; onPicked: v => hi.set(v) } }
    }
    NiriReset { visible: tab.sub === 0
        options: ["focusFollows", "warpPointer", "middlePaste", "mouseSpeed", "mouseAccel", "mouseScroll", "mouseNatural", "mouseLeft", "mouseMiddle", "hideTyping", "hideIdle"] }

    // ── touchpad ────────────────────────────────────────────────────────
    SettingsSection {
        visible: tab.sub === 1
        title: "Pointer and scrolling"
        NiriRow { id: ts; key: "touchpadSpeed"; label: "Pointer speed"
            Speed { value: ts.value || 0; onMoved: v => ts.set(v) } }
        NiriSwitch { key: "touchpadAccel"; label: "Pointer acceleration"; about: "Moving your finger faster takes the pointer further." }
        NiriRow { id: tw; key: "touchpadScroll"; label: "Scrolling speed"
            Scroll { value: tw.value || 1; onMoved: v => tw.set(v) } }
        NiriSwitch { key: "touchpadNatural"; label: "Natural scrolling"; about: "The page follows your fingers, like on a phone." }
    }
    SettingsSection {
        visible: tab.sub === 1
        title: "Tapping and clicking"
        NiriSwitch { id: tap; key: "touchpadTap"; label: "Tap to click"; about: "One finger clicks, two right-click, three middle-click." }
        NiriSwitch { visible: tap.value === true; key: "touchpadDrag"; label: "Tap and drag"; about: "Tap, then tap again and hold to drag something." }
        NiriSwitch { visible: tap.value === true; key: "touchpadDragLock"; label: "Keep hold while dragging"; about: "You can lift your finger for a moment without dropping it." }
        NiriRow { id: tc; key: "touchpadClick"; label: "Right-click by pressing"
            about: value === "clickfinger" ? "Press anywhere with two fingers." : "Press the bottom right corner."
            Choice { options: [{ v: "button-areas", t: "In the corner" }, { v: "clickfinger", t: "With two fingers" }]; value: tc.value; onPicked: v => tc.set(v) } }
        NiriSwitch { key: "touchpadLeft"; label: "Left-handed"; about: "Swaps left and right clicks." }
        NiriSwitch { key: "touchpadMiddle"; label: "Middle click with both buttons"; about: "For touchpads with real buttons: press left and right together." }
    }
    SettingsSection {
        visible: tab.sub === 1
        title: "When to ignore it"
        NiriSwitch { key: "touchpadDwt"; label: "While typing"; about: "So a palm on the touchpad doesn't move the pointer." }
        NiriSwitch { key: "touchpadOffWithMouse"; label: "While a mouse is plugged in" }
    }
    NiriReset { visible: tab.sub === 1
        options: ["touchpadSpeed", "touchpadAccel", "touchpadScroll", "touchpadNatural", "touchpadTap", "touchpadDrag", "touchpadDragLock", "touchpadClick", "touchpadLeft", "touchpadMiddle", "touchpadDwt", "touchpadOffWithMouse"] }

    // ── keyboard ────────────────────────────────────────────────────────
    onSubChanged: if (sub === 2) NiriOptions.loadLayouts()
    SettingsSection {
        visible: tab.sub === 2
        title: "Layouts"
        NiriRow { id: kl; key: "keyboardLayouts"; label: "Keyboard layouts"; stacked: true
            about: "The languages you type in, up to four. The first is the one you start with."
            readonly property var list: value || []
            function add(e) { const l = list.concat([e]); find.text = ""; query = ""; put(l) }
            function put(l) { set(l.map(e => ({ l: e.l, v: e.v || "" }))) }
            property string query: ""
            ColumnLayout {
                spacing: 6
                Repeater {
                    model: kl.list
                    RowLayout {
                        id: lay
                        required property var modelData
                        required property int index
                        spacing: 8
                        Rectangle {
                            Layout.preferredWidth: 360; implicitHeight: 34; radius: Theme.r(17)
                            color: Qt.rgba(1, 1, 1, 0.12); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.3)
                            Label { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; elide: Text.ElideRight; size: 13
                                    text: NiriOptions.layoutName(lay.modelData) }
                        }
                        Pill { visible: lay.index > 0; text: "Make first"
                            onClicked: kl.put([lay.modelData].concat(kl.list.filter((e, i) => i !== lay.index))) }
                        Pill { visible: kl.list.length > 1; text: "Remove"
                            onClicked: kl.put(kl.list.filter((e, i) => i !== lay.index)) }
                    }
                }
                AquaField {
                    id: find
                    visible: kl.list.length < 4
                    Layout.preferredWidth: 360; prefix: "󰍉"; placeholder: "Add a layout: type a language"
                    onEdited: t => kl.query = t
                }
                Repeater {
                    model: find.visible ? NiriOptions.findLayouts(kl.query) : []
                    Rectangle {
                        id: hit
                        required property var modelData
                        readonly property bool have: kl.list.some(e => e.l === modelData.l && (e.v || "") === modelData.v)
                        Layout.preferredWidth: 360; implicitHeight: 30; radius: Theme.r(12)
                        color: hma.containsMouse && !have ? Qt.rgba(1, 1, 1, 0.2) : "transparent"
                        Label { x: 14; anchors.verticalCenter: parent.verticalCenter; size: 12; width: parent.width - 28; elide: Text.ElideRight
                                text: hit.modelData.name + (hit.have ? "  ·  added" : ""); color: hit.have ? Theme.textDim : Theme.text }
                        MouseArea { id: hma; anchors.fill: parent; hoverEnabled: true; enabled: !hit.have; cursorShape: Qt.PointingHandCursor
                            onClicked: { Sound.play("toggle", 0.4); kl.add(hit.modelData) } }
                    }
                }
                Label { visible: find.visible && kl.query.trim() !== "" && NiriOptions.findLayouts(kl.query).length === 0
                        text: "No layout by that name"; size: 12; color: Theme.textDim }
            } }
        NiriRow { id: sw; key: "layoutSwitch"; visible: kl.list.length > 1; label: "Switch between them with"; stacked: true
            about: "The keyboard widget in the bar switches them too."
            Choice { options: [{ v: "", t: "Nothing" }, { v: "grp:alt_shift_toggle", t: "Alt + Shift" }, { v: "grp:ctrl_shift_toggle", t: "Ctrl + Shift" },
                               { v: "grp:caps_toggle", t: "Caps Lock" }, { v: "grp:toggle", t: "Right Alt" }]
                     value: sw.value; onPicked: v => sw.set(v) } }
        NiriSwitch { visible: kl.list.length > 1; key: "layoutPerWindow"; label: "Remember it for each window"; about: "Switching the layout in one window leaves the others as they are." }
    }
    SettingsSection {
        visible: tab.sub === 2
        title: "Keys"
        NiriRow { id: ck; key: "capsKey"; label: "Caps Lock key"; stacked: true
            Choice { options: [{ v: "", t: "Caps Lock" }, { v: "ctrl:nocaps", t: "Ctrl" }, { v: "caps:escape", t: "Escape" }, { v: "caps:backspace", t: "Backspace" }, { v: "compose:caps", t: "Compose" }, { v: "caps:none", t: "Nothing" }]
                     value: ck.value; onPicked: v => ck.set(v) } }
        NiriSwitch { key: "numlock"; label: "Num Lock on at login"; about: "Leave it off on small laptops where Num Lock turns letters into numbers." }
        NiriRow { id: rd; key: "repeatDelay"; label: "Repeat a held key after"
            ValueSlider { width: 300; from: 150; to: 1000; step: 25; glyph: "󰔛"; labelWidth: 60; value: rd.value || 600; format: v => (v / 1000).toFixed(2) + " s"; onMoved: v => rd.set(v) } }
        NiriRow { id: rr; key: "repeatRate"; label: "Repeating speed"
            ValueSlider { width: 300; from: 5; to: 80; step: 1; glyph: "󰓅"; labelWidth: 60; fill: Theme.mint; value: rr.value || 25; format: v => Math.round(v) + " /s"; onMoved: v => rr.set(Math.round(v)) } }
        RowLayout {
            Layout.bottomMargin: 8; spacing: 10
            Label { text: "Try it"; size: 12; color: Theme.textDim }
            AquaField { Layout.preferredWidth: 300; placeholder: "Type here, or hold a key" }
        }
    }
    NiriReset { visible: tab.sub === 2
        options: ["keyboardLayouts", "layoutSwitch", "layoutPerWindow", "capsKey", "numlock", "repeatDelay", "repeatRate"] }
}
