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
import qs.core
import qs.services
import qs.wallpaper
import qs.bar
import qs.notifications
import qs.launcher
import qs.dock
import qs.control
import qs.osd
import qs.welcome
import qs.lock
import qs.widgets
import qs.pets
import qs.settings
import qs.recorder
import "settings/Pages.js" as SettingsIndex

// Project AQUA — a Frutiger Aero desktop shell for niri.
ShellRoot {
    // No live reload when the shell's files change. A reload while the
    // screen is locked crashes the shell (Quickshell asks niri for a second
    // lock surface per screen; niri drops it for the protocol error) and
    // leaves the session locked with nothing to unlock it. Updates restart
    // the shell themselves, and never while locked. AQUA_DEV=1 turns live
    // reload back on for working on AQUA.
    settings.watchFiles: Quickshell.env("AQUA_DEV") === "1"
    // a soft bubble "bloop" whenever the focused workspace changes
    readonly property var focusedWs: Niri.workspaces.values.find(w => w.focused) ?? null
    property bool wsReady: false
    // keep the niri window-rules file in step with the settings
    readonly property string rulesFile: WindowRules.path
    // singletons are made on first use; touch Sound now so the typing-sound
    // player starts with the shell, not with the first desktop sound
    readonly property bool typingSoundsOn: Sound.typingOn
    readonly property int batteryWatch: BatteryAlerts.warned      // starts the low-battery warnings
    readonly property bool nightLightOn: NightLight.enabled        // and night light
    readonly property int clipboardItems: Clipboard.items.length   // and the clipboard history
    readonly property int screenCount: Object.keys(Outputs.outputs).length   // and niri's screen settings file
    readonly property bool niriOptionsReady: NiriOptions.ready               // and niri's own options
    readonly property bool wallColoursOn: WallColours.on                      // and colours from the wallpaper
    // a bubble when the layout changes, or Caps Lock goes on or off
    property bool keysReady: false
    Timer { running: true; interval: 3000; onTriggered: keysReady = true }
    Connections {
        target: Niri
        function onLayoutIdxChanged() { if (keysReady && Niri.layouts.length > 1) Ui.flashOsd("keys", Niri.layoutShort, true, Niri.layoutName, "󰌌") }
    }
    Connections {
        target: LockKeys
        function onCapsChanged() { if (keysReady) Ui.flashOsd("keys", "Caps Lock", LockKeys.caps, LockKeys.caps ? "on" : "off", "󰪛") }
    }
    onFocusedWsChanged: if (wsReady && focusedWs) Sound.play("workspace", 0.5)
    Timer { running: true; interval: 3000; onTriggered: root.wsReady = true }

    id: root

    Binding { target: Ui; property: "fullscreen"; value: Niri.allCovered === 2 }
    Binding { target: Ui; property: "desktopCovered"; value: Niri.allCovered >= (Theme.perf === "max" ? 2 : 1) }
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Gadgets {} }
    Variants { model: Screens.barScreens; Bar {} }
    Variants { model: Quickshell.screens; Popups {} }
    Variants { model: Config.data.dockEnabled ? Screens.dockScreens : []; Dock {} }
    Variants { model: Ui.barFramed ? Screens.barScreens : []; BarFrame {} }
    Binding { target: Ui; property: "focusedScreen"; value: Screens.focused }
    Variants { model: Quickshell.screens; Launcher {} }
    Variants { model: Quickshell.screens; ControlCenter {} }
    Variants { model: Quickshell.screens; CalendarPopup {} }
    Variants { model: Quickshell.screens; Osd {} }
    Variants { model: Quickshell.screens; Robot {} }
    Variants { model: Quickshell.screens; CapturePicker {} }
    Variants { model: Quickshell.screens; SessionMenu {} }
    Variants { model: Quickshell.screens; AuthDialog {} }
    Lock { id: lockUi }
    GadgetStudio {}
    Settings {}
    Setup {}
    WhatsNew {}
    // a new install: the setup, once the desktop is up
    Timer { running: !Config.data.setupDone; interval: 2500; onTriggered: Ui.setup = true }

    // a pop when an app's window closes, in time with niri's bubble-pop
    // close animation. Compares the window list with the last one; the
    // first list after startup only sets the baseline.
    QtObject {
        id: closeSounds
        property var seen: []
        property bool ready: false
        readonly property var current: Niri.windows.values
        onCurrentChanged: {
            const now = Array.from(current)
            if (ready && seen.some(w => now.indexOf(w) < 0)) Sound.play("close", 0.9)
            seen = now
            ready = true
        }
    }

    // keybinds reach the shell through IPC: `qs -c aqua ipc call <target> <fn>`
    // or, for shortcuts, down a direct line: scripts/aqua-do.sh writes
    // "target<tab>function<tab>argument<tab>" and it lands here
    Process {
        id: line
        running: true
        command: [Quickshell.shellDir + "/scripts/aqua-do.sh", "--listen"]
        stdout: SplitParser { onRead: l => root.told(l) }
        onRunningChanged: if (!running) lineAgain.restart()
    }
    // existing shortcuts move to it once (the old file: shortcuts.kdl.pre-direct)
    Timer { interval: 4000; running: true; onTriggered: Quickshell.execDetached(["python3", "-I", Quickshell.shellDir + "/scripts/aqua-shortcuts.py", "speed-up"]) }
    Timer { id: lineAgain; interval: 3000; onTriggered: line.running = true }
    function told(l) {
        const w = l.split("\t"), target = w[0], fn = w[1] || ""
        const args = w.slice(2, -1).map(x => /^-?\d+(\.\d+)?$/.test(x) ? Number(x) : x)
        const h = target === "aqua" ? aquaIpc : target === "lock" ? lockUi.ipc : null
        if (!h || fn === "destroy" || typeof h[fn] !== "function" || h[fn].length !== args.length) {
            console.warn("aqua-do: don't know \"" + w.join(" ").trim() + "\"")
            return
        }
        h[fn](...args)
    }
    IpcHandler {
        id: aquaIpc
        target: "aqua"
        // a profile picture from a file (cropped square to ~/.face); "" removes it
        function setFace(path: string): void { if (path) UserInfo.setFace(path); else UserInfo.removeFace() }
        function micMute(): void { Audio.toggleInputMute() }
        function nightLight(): void { NightLight.toggle() }
        function keepAwake(): void { Session.keepAwake = !Session.keepAwake }
        // the power menu; or straight to an action (it still counts down)
        function power(): void { Session.menu = !Session.menu; if (!Session.menu) Session.cancel() }
        function session(action: string): void { Session.ask(action) }
        // start an app by desktop id, the way the launcher and dock do
        function launch(appId: string): string {
            const e = Apps.byId(appId)
            if (!e) return "no app " + appId
            Apps.launch(e)
            const look = WindowRules.lookForEntry(e)
            return e.name + (look ? " (" + look.theme + ")" : "")
        }
        function launcher(): void { Ui.launcher = !Ui.launcher; if (Ui.launcher) Sound.play("swoosh") }
        function emoji(): void { Ui.launcherPrefill = ":"; Ui.launcher = true; Sound.play("swoosh") }
        function clipboard(): void { Ui.launcherPrefill = ";"; Ui.launcher = true; Sound.play("swoosh") }
        function launcherQuery(text: string): void { Ui.launcherPrefill = text; Ui.launcher = true }
        function control(): void { Ui.control = !Ui.control; if (Ui.control) Sound.play("swoosh") }
        function calendar(): void { Ui.calendar = !Ui.calendar }
        // control center with the Bluetooth device list open
        function bluetooth(): void { Ui.wifiList = false; Ui.btList = true; Ui.control = true; Sound.play("swoosh") }
        function wifi(): void { Ui.btList = false; Ui.wifiList = true; Ui.control = true; Net.scan(); Sound.play("swoosh") }
        function gadgets(): void { Ui.gadgets = !Ui.gadgets; Sound.play("toggle") }
        // open Settings, optionally at a page: general appearance windows connections sound display desktop dock about
        function settings(page: string): void { Ui.openSettings(page || "general") }
        function closeSettings(): void { Ui.settings = false }
        // the first-run setup, again
        function setup(): void { Ui.setup = !Ui.setup }
        // the release notes
        function whatsnew(): void { Ui.whatsNew = !Ui.whatsNew }
        // the keyboard: layouts, the one in use, Caps and Num Lock, as JSON
        function keyboard(): string {
            return JSON.stringify({ layouts: Niri.layouts, current: Niri.layoutName, short: Niri.layoutShort, caps: LockKeys.caps, num: LockKeys.num })
        }
        // every screen and what it gets, as JSON
        function screens(): string {
            return JSON.stringify(Screens.list.map(x => ({ name: x.name, model: x.model, main: x === Screens.main, focused: x === Screens.focused,
                bar: Screens.pref(x.name, "bar", true), dock: Screens.pref(x.name, "dock", true), wallpaper: Wallpapers.entryFor(x.name) })))
        }
        // pick an app's palette (sky, lagoon, leaf, aurora, pearl) and turn
        // its Aqua look on
        function aquaPalette(appId: string, palette: string): string {
            if (!WindowRules.styles[palette]) return "palettes: " + WindowRules.styleIds.join(", ")
            if (!WindowRules.aquaOn(appId)) WindowRules.toggleAqua(appId)
            WindowRules.apply(appId, "aquaStyle", palette === Config.data.windows.aquaStyle ? undefined : palette)
            return appId + " " + palette
        }
        // an app's own Aqua look strength, 0–100 (Tint, Restyle, Full Aqua)
        function aquaStrength(appId: string, percent: int): string {
            if (!WindowRules.aquaOn(appId)) WindowRules.toggleAqua(appId)
            WindowRules.apply(appId, "aquaStrength", Math.max(0, Math.min(100, percent)) / 100)
            return appId + " " + percent + "% (" + WindowRules.stageName(percent / 100) + ")"
        }
        // forget every window rule for an app
        function resetApp(appId: string): void { WindowRules.reset(appId) }
        // drop notifications whose summary starts with this text
        function dismissNotifications(summary: string): int {
            const hit = Notifs.history.filter(h => summary && (h.summary || "").indexOf(summary) === 0)
            for (const h of hit) Notifs.dismiss(h)
            return hit.length
        }
        // the Aqua look for one app (default: the focused window's), like
        // Dark Reader's per-site toggle. Prints the new state.
        function aquaLook(appId: string): string {
            const id = appId || (Niri.focusedWindow ? Niri.focusedWindow.appId : "")
            if (!id) return "no focused window"
            if (WindowRules.isShell(id)) return "AQUA's own windows already have the look"
            const on = WindowRules.toggleAqua(id)
            Sound.play(on ? "bubble" : "toggle")
            Ui.flashOsd("aqua", WindowRules.appName(id), on)
            return id + (on ? " on" : " off")
        }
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
        function setWallpaper(name: string): void { Config.set("wallpaper", name) }
        function setAnimation(v: real): void { Config.set("animationIntensity", v) }
        // styles: one pack sets palette, glass, shape, fonts, motion, particles, sounds
        function style(id: string): string { if (!Style.apply(id)) return "styles: " + Style.list.map(p => p.id).join(", "); Sound.play("swoosh"); return id }
        function styleWallpaper(on: bool): void { Wallpapers.setFollowStyle(on) }
        function styles(): string { return JSON.stringify(Style.list.map(p => ({ id: p.id, name: p.name, user: p.user }))) }
        function styleState(): string { return JSON.stringify({ id: Style.id, name: Style.name, particles: Theme.particles, voice: Theme.soundVoice, radius: Theme.radiusScale, speed: Theme.speed, fontUi: Theme.fontUi, fontDisplay: Theme.fontDisplay, accent: "" + Theme.accent, glassFill: "" + Theme.glassFill }) }
        function warmApp(id: string): string { const e = Apps.byId(id); Apps.warm(e); return e && Apps.services[e.id] ? "warming " + e.id : "not warmable: " + id }
        // the capture bar: screenshots and screen recording in one. capture
        // opens it on Screenshot, record on Record (or stops a recording);
        // recordScreen records the focused screen straight away
        function capture(): string { Recorder.capture(); return Recorder.ui }
        function screenshot(): string { Recorder.capture(); return Recorder.ui }
        function record(): string { Recorder.toggle(); return Recorder.state }
        function captureMode(mode: string): string { Recorder.setMode(mode); return Recorder.mode }      // shot | record
        function captureGo(): string { Recorder.goRequested(Ui.focusedScreen ? Ui.focusedScreen.name : ""); return Recorder.ui }  // = Enter
        function captureAim(aim: string): string { if (Recorder.ui === "picking") Recorder.aim = aim; return Recorder.aim } // area | screen | window
        function screenshotScreen(): string { Recorder.shootNow({ screen: Ui.focusedScreen ? Ui.focusedScreen.name : "" }); return Recorder.ui }
        function screenshotWindow(): string { if (Niri.focusedWindow) Recorder.shootNow({ window: Niri.focusedWindow.id }); return Recorder.ui }
        function recordScreen(): string { if (Recorder.state === "idle") Recorder.begin({ output: Ui.focusedScreen ? Ui.focusedScreen.name : "" }); return Recorder.state }
        function recordStop(): string { Recorder.stop(); return Recorder.state }
        function recordState(): string { return JSON.stringify({ state: Recorder.state, ui: Recorder.ui, mode: Recorder.mode, aim: Recorder.aim, elapsed: Recorder.elapsed, file: Recorder.file, folder: Recorder.folder, lastShot: Recorder.lastShot }) }
        function addWallpaper(path: string): void { Wallpapers.addFile(path) }
        function removeWallpaper(name: string): void { Wallpapers.remove(name) }
        function wallpaperFolder(path: string): void { if (path) Config.set("wallpaperFolder", path); else Wallpapers.clearFolder() }
        function wallpaperState(): string {
            return JSON.stringify({ current: Wallpapers.current, pick: Config.data.wallpaper, adding: Wallpapers.adding,
                                    grading: Wallpapers.grading, revision: Wallpapers.revision, folder: Wallpapers.folderImages.length,
                                    error: Wallpapers.addError, image: Wallpapers.image("night") })
        }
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
