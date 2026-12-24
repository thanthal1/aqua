.pragma library
// What a keyboard shortcut can do, in words: used to name the shortcuts in
// Settings › Shortcuts and to offer them when making a new one.
//
// A shortcut's action is niri's own text, e.g. `focus-workspace 3;` or
// `spawn "~/.config/quickshell/aqua/scripts/aqua-do.sh" "aqua" "launcher";`.

// AQUA's own commands: `aqua-do.sh <target> <fn> [arg]`, or the slower
// `qs -c aqua ipc call <target> <fn> [arg]`. aqua-shortcuts.py corrects the
// path if the config folder is somewhere else.
var DO = "~/.config/quickshell/aqua/scripts/aqua-do.sh"
var aqua = [
    { fn: "launcher", t: "Open the launcher" },
    { fn: "emoji", t: "Emoji picker" },
    { fn: "clipboard", t: "Clipboard history" },
    { fn: "control", t: "Open the Control Center" },
    { fn: "settings", arg: "", t: "Open Settings" },
    { fn: "gadgets", t: "Show or hide the gadgets" },
    { fn: "studio", t: "Open the Gadget Studio" },
    { fn: "aquaLook", arg: "", t: "Aqua look on or off for this app" },
    { fn: "dnd", t: "Do not disturb on or off" },
    { fn: "phase", t: "Wallpaper: next time of day" },
    { fn: "wallpaper", t: "Wallpaper: next picture" },
    { fn: "capture", t: "Screenshot: the capture bar" },
    { fn: "screenshotScreen", t: "Screenshot the whole screen now" },
    { fn: "screenshotWindow", t: "Screenshot the window now" },
    { fn: "record", t: "Record the screen (again to stop)" },
    { fn: "recordScreen", t: "Record the whole screen now" },
    { target: "lock", fn: "lock", t: "Lock the screen" },
    { fn: "nightLight", t: "Night light on or off" },
    { fn: "keepAwake", t: "Keep awake on or off" },
    { fn: "power", t: "Power menu: lock, sleep, log out, restart, shut down" },
    { fn: "volume", arg: "0.05", t: "Volume up" },
    { fn: "volume", arg: "-0.05", t: "Volume down" },
    { fn: "mute", t: "Mute or unmute" },
    { fn: "micMute", t: "Microphone mute or unmute" },
    { fn: "brightness", arg: "0.05", t: "Brightness up" },
    { fn: "brightness", arg: "-0.05", t: "Brightness down" },
    { fn: "closeAll", t: "Close AQUA's panels" }
]

// niri's actions, by what they're for. arg: "int" | "text", with a default
var niri = [
    { cat: "Windows", id: "close-window", t: "Close the window" },
    { cat: "Windows", id: "fullscreen-window", t: "Fullscreen" },
    { cat: "Windows", id: "toggle-windowed-fullscreen", t: "Fullscreen inside the window's tile" },
    { cat: "Windows", id: "maximize-column", t: "Maximize the column" },
    { cat: "Windows", id: "maximize-window-to-edges", t: "Maximize to the screen edges" },
    { cat: "Windows", id: "center-column", t: "Centre the column" },
    { cat: "Windows", id: "center-window", t: "Centre the window" },
    { cat: "Windows", id: "toggle-window-floating", t: "Float or tile the window" },
    { cat: "Windows", id: "switch-focus-between-floating-and-tiling", t: "Switch between floating and tiled windows" },
    { cat: "Windows", id: "toggle-column-tabbed-display", t: "Show the column as tabs" },
    { cat: "Windows", id: "consume-window-into-column", t: "Pull the next window into this column" },
    { cat: "Windows", id: "expel-window-from-column", t: "Push the window out of its column" },
    { cat: "Windows", id: "consume-or-expel-window-left", t: "Move the window into the column on the left" },
    { cat: "Windows", id: "consume-or-expel-window-right", t: "Move the window into the column on the right" },
    { cat: "Windows", id: "switch-preset-column-width", t: "Cycle the column width" },
    { cat: "Windows", id: "switch-preset-window-height", t: "Cycle the window height" },
    { cat: "Windows", id: "reset-window-height", t: "Reset the window height" },
    { cat: "Windows", id: "expand-column-to-available-width", t: "Widen the column to fill the space" },
    { cat: "Windows", id: "set-column-width", arg: "text", def: "+10%", t: "Column width" },
    { cat: "Windows", id: "set-window-height", arg: "text", def: "+10%", t: "Window height" },
    { cat: "Focus", id: "focus-column-left", t: "Focus the column on the left" },
    { cat: "Focus", id: "focus-column-right", t: "Focus the column on the right" },
    { cat: "Focus", id: "focus-column-first", t: "Focus the first column" },
    { cat: "Focus", id: "focus-column-last", t: "Focus the last column" },
    { cat: "Focus", id: "focus-window-up", t: "Focus the window above" },
    { cat: "Focus", id: "focus-window-down", t: "Focus the window below" },
    { cat: "Focus", id: "focus-window-or-workspace-up", t: "Focus the window above, or the workspace above" },
    { cat: "Focus", id: "focus-window-or-workspace-down", t: "Focus the window below, or the workspace below" },
    { cat: "Focus", id: "focus-window-previous", t: "Focus the previous window" },
    { cat: "Focus", id: "focus-monitor-left", t: "Focus the screen on the left" },
    { cat: "Focus", id: "focus-monitor-right", t: "Focus the screen on the right" },
    { cat: "Move", id: "move-column-left", t: "Move the column left" },
    { cat: "Move", id: "move-column-right", t: "Move the column right" },
    { cat: "Move", id: "move-column-to-first", t: "Move the column to the start" },
    { cat: "Move", id: "move-column-to-last", t: "Move the column to the end" },
    { cat: "Move", id: "move-window-up", t: "Move the window up" },
    { cat: "Move", id: "move-window-down", t: "Move the window down" },
    { cat: "Move", id: "move-window-up-or-to-workspace-up", t: "Move the window up, or to the workspace above" },
    { cat: "Move", id: "move-window-down-or-to-workspace-down", t: "Move the window down, or to the workspace below" },
    { cat: "Move", id: "move-column-to-monitor-left", t: "Move the column to the screen on the left" },
    { cat: "Move", id: "move-column-to-monitor-right", t: "Move the column to the screen on the right" },
    { cat: "Workspaces", id: "focus-workspace", arg: "int", def: "1", t: "Go to workspace" },
    { cat: "Workspaces", id: "focus-workspace-up", t: "Go to the workspace above" },
    { cat: "Workspaces", id: "focus-workspace-down", t: "Go to the workspace below" },
    { cat: "Workspaces", id: "focus-workspace-previous", t: "Go back to the previous workspace" },
    { cat: "Workspaces", id: "move-column-to-workspace", arg: "int", def: "1", t: "Move the column to workspace" },
    { cat: "Workspaces", id: "move-window-to-workspace", arg: "int", def: "1", t: "Move the window to workspace" },
    { cat: "Workspaces", id: "move-column-to-workspace-up", t: "Move the column to the workspace above" },
    { cat: "Workspaces", id: "move-column-to-workspace-down", t: "Move the column to the workspace below" },
    { cat: "Workspaces", id: "move-workspace-up", t: "Move the workspace up" },
    { cat: "Workspaces", id: "move-workspace-down", t: "Move the workspace down" },
    { cat: "Workspaces", id: "toggle-overview", t: "Overview" },
    { cat: "Screen", id: "screenshot", t: "Screenshot (pick an area)" },
    { cat: "Screen", id: "screenshot-screen", t: "Screenshot the whole screen" },
    { cat: "Screen", id: "screenshot-window", t: "Screenshot the window" },
    { cat: "Screen", id: "power-off-monitors", t: "Turn the screens off" },
    { cat: "Session", id: "show-hotkey-overlay", t: "Show niri's list of shortcuts" },
    { cat: "Session", id: "toggle-keyboard-shortcuts-inhibit", t: "Let the focused app have every key" },
    { cat: "Session", id: "quit", t: "Log out" }
]

var niriById = {}
for (var i = 0; i < niri.length; i++) niriById[niri[i].id] = niri[i]

// the words of an action: ["spawn", "qs", "-c", …] (strings unquoted)
function words(action) {
    var out = [], re = /"((?:[^"\\]|\\.)*)"|r(#*)"([\s\S]*?)"\2|([^\s;{}"]+)/g, m
    var text = (action || "").replace(/;\s*$/, "")
    while ((m = re.exec(text)) !== null) {
        if (m[1] !== undefined) out.push(m[1].replace(/\\(.)/g, "$1"))
        else if (m[3] !== undefined) out.push(m[3])
        else out.push(m[4])
    }
    return out
}

function quote(s) { return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"' }

// action text for each kind of shortcut
function aquaAction(a) {
    var w = [DO, a.target || "aqua", a.fn]
    if (a.arg !== undefined) w.push(a.arg)
    return "spawn " + w.map(quote).join(" ") + ";"
}
function appAction(id) { return "spawn " + [DO, "aqua", "launch", id].map(quote).join(" ") + ";" }
function commandAction(cmd) {
    // one kitty for every window: the next one opens much sooner
    if (cmd.trim() === "kitty") return 'spawn "kitty" "-1" "--instance-group" "aqua";'
    return "spawn " + ["sh", "-c", cmd].map(quote).join(" ") + ";"
}
function niriAction(id, arg) {
    var a = niriById[id]
    if (!a || !a.arg) return id + ";"
    return id + " " + (a.arg === "int" ? String(parseInt(arg) || 1) : quote(arg === undefined || arg === "" ? a.def : arg)) + ";"
}

// What the action is: {kind: aqua|app|command|niri|other, …}
function parse(action) {
    var w = words(action)
    if (!w.length) return { kind: "other" }
    if (w[0] === "spawn") {
        var s = w.slice(1)
        var at = /(^|\/)aqua-do\.sh$/.test(s[0] || "") ? 1
               : s[0] === "qs" && s[1] === "-c" && s[2] === "aqua" && s[3] === "ipc" && s[4] === "call" ? 5 : 0
        if (at && s.length > at) {
            var target = s[at], fn = s[at + 1], arg = s[at + 2]
            if (target === "aqua" && fn === "launch") return { kind: "app", app: arg || "" }
            for (var i = 0; i < aqua.length; i++) {
                var a = aqua[i]
                if ((a.target || "aqua") === target && a.fn === fn && (a.arg === undefined || a.arg === arg || (a.arg === "" && arg === undefined)))
                    return { kind: "aqua", entry: a, index: i }
            }
            return { kind: "aqua", entry: { fn: fn, target: target, arg: arg, t: "AQUA: " + fn + (arg ? " " + arg : "") } }
        }
        if (s[0] === "kitty" && s.slice(1).join(" ") === "-1 --instance-group aqua") return { kind: "command", command: "kitty", raw: true }
        if (s.length === 3 && s[0] === "sh" && s[1] === "-c") return { kind: "command", command: s[2] }
        return { kind: "command", command: s.map(function (x) { return /\s/.test(x) ? quote(x) : x }).join(" "), raw: true }
    }
    if (w[0] === "spawn-sh") return { kind: "command", command: w[1] || "" }
    return { kind: "niri", id: w[0], arg: w[1], entry: niriById[w[0]] }
}

// words for an action; appName(id) turns a desktop id into a name
function describe(action, appName) {
    var p = parse(action)
    if (p.kind === "aqua") return p.entry.t
    if (p.kind === "app") return "Open " + (appName ? appName(p.app) : p.app)
    if (p.kind === "command") return p.raw && !/\s/.test(p.command) ? "Open " + p.command : "Run: " + p.command
    if (p.kind === "niri") {
        if (!p.entry) return p.id.replace(/-/g, " ").replace(/^./, function (c) { return c.toUpperCase() }) + (p.arg !== undefined ? " " + p.arg : "")
        if (p.entry.arg) return p.entry.t + " " + (p.arg !== undefined ? p.arg : p.entry.def)
        return p.entry.t
    }
    return action
}

// ---- keys ----
// niri spells keys as XKB names joined with +; Mod is Super.
var pretty = {
    Mod: "Super", Super: "Super", Ctrl: "Ctrl", Control: "Ctrl", Alt: "Alt", Shift: "Shift", ISO_Level3_Shift: "AltGr",
    Return: "Enter", Escape: "Esc", Page_Down: "Page Down", Page_Up: "Page Up", BackSpace: "Backspace",
    Slash: "/", Backslash: "\\", Comma: ",", Period: ".", Minus: "-", Equal: "=", Semicolon: ";", Apostrophe: "'",
    Grave: "`", BracketLeft: "[", BracketRight: "]", Print: "Print Screen", Space: "Space",
    XF86AudioRaiseVolume: "Volume Up", XF86AudioLowerVolume: "Volume Down", XF86AudioMute: "Mute",
    XF86AudioMicMute: "Mic Mute", XF86AudioPlay: "Play", XF86AudioPause: "Pause", XF86AudioNext: "Next track",
    XF86AudioPrev: "Previous track", XF86AudioStop: "Stop", XF86MonBrightnessUp: "Brightness Up", XF86MonBrightnessDown: "Brightness Down",
    WheelScrollDown: "Scroll down", WheelScrollUp: "Scroll up", WheelScrollLeft: "Scroll left", WheelScrollRight: "Scroll right",
    TouchpadScrollDown: "Touchpad scroll down", TouchpadScrollUp: "Touchpad scroll up",
    MouseLeft: "Left click", MouseRight: "Right click", MouseMiddle: "Middle click", Left: "←", Right: "→", Up: "↑", Down: "↓"
}
function keyParts(keys) {
    return String(keys || "").split("+").filter(function (s) { return s.length }).map(function (k) {
        for (var n in pretty) if (n.toLowerCase() === k.toLowerCase()) return pretty[n]
        return k.length === 1 ? k.toUpperCase() : k
    })
}
// the same keys, however they're spelled (Mod/Super, case, order of modifiers)
function norm(keys) {
    return String(keys || "").split("+").map(function (k) {
        k = k.trim().toLowerCase()
        if (k === "super" || k === "win" || k === "meta" || k === "logo") return "mod"
        if (k === "control") return "ctrl"
        return k
    }).sort().join("+")
}

// A key press (Qt) as niri's key name, or "" for a lone modifier.
// Shifted symbols go back to their key: niri binds Mod+Shift+Slash, not "?".
var unshift = {
    0x21: "1", 0x40: "2", 0x23: "3", 0x24: "4", 0x25: "5", 0x5e: "6", 0x26: "7", 0x2a: "8", 0x28: "9", 0x29: "0",
    0x3f: "Slash", 0x3c: "Comma", 0x3e: "Period", 0x5f: "Minus", 0x2b: "Equal", 0x7b: "BracketLeft", 0x7d: "BracketRight",
    0x3a: "Semicolon", 0x22: "Apostrophe", 0x7e: "Grave", 0x7c: "Backslash"
}
var symbols = { 0x2f: "Slash", 0x5c: "Backslash", 0x2c: "Comma", 0x2e: "Period", 0x2d: "Minus", 0x3d: "Equal",
    0x3b: "Semicolon", 0x27: "Apostrophe", 0x60: "Grave", 0x5b: "BracketLeft", 0x5d: "BracketRight", 0x20: "Space" }
var special = {
    0x01000000: "Escape", 0x01000001: "Tab", 0x01000002: "Tab", 0x01000003: "BackSpace", 0x01000004: "Return", 0x01000005: "Return",
    0x01000006: "Insert", 0x01000007: "Delete", 0x01000009: "Print", 0x01000010: "Home", 0x01000011: "End",
    0x01000012: "Left", 0x01000013: "Up", 0x01000014: "Right", 0x01000015: "Down", 0x01000016: "Page_Up", 0x01000017: "Page_Down",
    0x01000070: "XF86AudioLowerVolume", 0x01000071: "XF86AudioMute", 0x01000072: "XF86AudioRaiseVolume",
    0x01000080: "XF86AudioPlay", 0x01000081: "XF86AudioStop", 0x01000082: "XF86AudioPrev", 0x01000083: "XF86AudioNext",
    0x01000085: "XF86AudioPause", 0x01000086: "XF86AudioPlay", 0x010000b2: "XF86MonBrightnessUp", 0x010000b3: "XF86MonBrightnessDown",
    0x010000e2: "XF86AudioMicMute"
}
var modifierKeys = [0x01000020, 0x01000021, 0x01000022, 0x01000023, 0x01000053, 0x01000054, 0x01001103, 0x01000024, 0x01000025]
function keyName(key) {
    if (modifierKeys.indexOf(key) >= 0) return ""
    if (key >= 0x41 && key <= 0x5a) return String.fromCharCode(key)
    if (key >= 0x30 && key <= 0x39) return String.fromCharCode(key)
    if (key >= 0x01000030 && key <= 0x01000047) return "F" + (key - 0x01000030 + 1)
    if (unshift[key]) return unshift[key]
    if (symbols[key]) return symbols[key]
    if (special[key]) return special[key]
    return ""
}
