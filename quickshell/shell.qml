//@ pragma UseQApplication
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_SCALE_FACTOR=1
//@ pragma Env QT_AUTO_SCREEN_SCALE_FACTOR=0
//@ pragma Env XCURSOR_THEME=Aqua
//@ pragma Env XCURSOR_SIZE=28
//@ pragma IconTheme Papirus
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Niri
import qs.core
import qs.services
import qs.wallpaper
import qs.bar
import qs.notifications
import qs.launcher
import qs.dock
import qs.control
import qs.osd
import qs.lock
import qs.widgets
import qs.pets
import qs.settings
import "settings/Pages.js" as SettingsIndex

// Project AQUA — a Frutiger Aero desktop shell for niri.
ShellRoot {
    // a soft bubble "bloop" whenever the focused workspace changes
    readonly property var focusedWs: Niri.workspaces.values.find(w => w.focused) ?? null
    property bool wsReady: false
    // keep the niri window-rules file in step with the settings
    readonly property string rulesFile: WindowRules.path
    onFocusedWsChanged: if (wsReady && focusedWs) Sound.play("workspace", 0.5)
    Timer { running: true; interval: 3000; onTriggered: root.wsReady = true }

    id: root

    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Gadgets {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Popups {} }
    Variants { model: Quickshell.screens; Dock {} }
    Variants { model: Quickshell.screens; Launcher {} }
    Variants { model: Quickshell.screens; ControlCenter {} }
    Variants { model: Quickshell.screens; CalendarPopup {} }
    Variants { model: Quickshell.screens; Osd {} }
    Variants { model: Quickshell.screens; Pets {} }
    Variants { model: Quickshell.screens; Robot {} }
    Lock {}
    GadgetStudio {}
    Settings {}

    // keybinds reach the shell through IPC: `qs -c aqua ipc call <target> <fn>`
    IpcHandler {
        target: "aqua"
        function launcher(): void { Ui.launcher = !Ui.launcher; if (Ui.launcher) Sound.play("swoosh") }
        function control(): void { Ui.control = !Ui.control; if (Ui.control) Sound.play("swoosh") }
        function calendar(): void { Ui.calendar = !Ui.calendar }
        // control center with the Bluetooth device list open
        function bluetooth(): void { Ui.btList = true; Ui.control = true; Sound.play("swoosh") }
        function gadgets(): void { Ui.gadgets = !Ui.gadgets; Sound.play("toggle") }
        // open Settings, optionally at a page: general appearance windows connections sound display desktop dock about
        function settings(page: string): void { Ui.openSettings(page || "general") }
        function closeSettings(): void { Ui.settings = false }
        // open Settings at the best match for a search, e.g. "bluetooth devices"
        function settingsFind(query: string): string {
            const r = SettingsIndex.search(query)
            if (!r.length) return "no match"
            Ui.openSettings(r[0].page, r[0].sub, r[0].key)
            return r[0].label
        }
        function studio(): void { Ui.studio = !Ui.studio; if (Ui.studio) Sound.play("swoosh") }
        function editGadget(uid: string): void { Ui.openStudio("edit", uid) }
        // the desktop's gadgets as JSON: [{uid, type, title, x, y}]
        function listGadgets(): string { return JSON.stringify(GadgetStore.list()) }
        function addGadget(type: string): string { return GadgetStore.add(type) }
        function removeGadget(uid: string): void { GadgetStore.remove(uid) }
        function exportGadget(uid: string): string { return GadgetStore.exportGadget(uid) }
        // add a gadget from an aqua-gadget JSON file (its commands still need your OK in the Studio)
        function importGadget(path: string): void { GadgetStore.importFile(path) }
        function dnd(): void { Ui.dnd = !Ui.dnd; Sound.play("toggle") }
        function phase(): void { Daylight.cyclePhase(); Sound.play("swoosh") }
        function wallpaper(): void { Wallpapers.next(); Sound.play("swoosh") }
        function closeAll(): void { Ui.closeAll() }
        function volume(delta: real): void { Audio.setVolume(Audio.volume + delta); Ui.osd = "volume"; Sound.play("drop", 0.6) }
        function mute(): void { Audio.toggleMute(); Ui.osd = "volume" }
        function brightness(delta: real): void { Brightness.set(Brightness.value + delta); Ui.osd = "brightness" }
        function sound(name: string): void { Sound.play(name) }
    }

    // startup chime once per login session
    Process {
        running: true
        command: ["sh", "-c", "f=${XDG_RUNTIME_DIR:-/tmp}/aqua-chimed; [ -e $f ] && exit 1; touch $f"]
        onExited: code => { if (code === 0) Sound.play("startup", 0.9) }
    }
}
