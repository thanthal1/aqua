.pragma library
// The settings pages, and the search index over every setting on them.
// (noctalia keeps a generated index the same way: search finds a setting
// without loading its page, then the page opens and the row lights up.)

var pages = [
    { id: "general",     t: "General",        g: "󰒓", file: "tabs/GeneralTab.qml" },
    { id: "appearance",  t: "Appearance",     g: "󰏘", file: "tabs/AppearanceTab.qml" },
    { id: "windows",     t: "Windows",        g: "󰖯", file: "tabs/WindowsTab.qml", subs: ["Look", "Layout & movement", "Per app"] },
    { id: "input",       t: "Mouse & keyboard", g: "󰍽", file: "tabs/InputTab.qml", subs: ["Mouse", "Touchpad", "Keyboard"] },
    { id: "connections", t: "Connections",    g: "󰖩", file: "tabs/ConnectionsTab.qml", subs: ["Wi-Fi", "Bluetooth"] },
    { id: "sound",       t: "Sound",          g: "󰕾", file: "tabs/SoundTab.qml" },
    { id: "shortcuts",   t: "Shortcuts",      g: "󰌌", file: "tabs/ShortcutsTab.qml" },
    { id: "display",     t: "Display & lock", g: "󰍹", file: "tabs/DisplayTab.qml" },
    { id: "desktop",     t: "Desktop",        g: "󰖲", file: "tabs/DesktopTab.qml", subs: ["Gadgets", "Pets", "World clocks"] },
    { id: "dock",        t: "Bar & dock",     g: "󰘔", file: "tabs/DockTab.qml" },
    { id: "about",       t: "About",          g: "󰋽", file: "tabs/AboutTab.qml" }
];

// [page, sub, key, label, extra search words]
var entries = [
    ["general", 0, "profilePicture", "Profile picture", "avatar face photo picture user account icon pfp"],
    ["general", 0, "clipboardHistory", "Clipboard history", "clipboard copy paste history cliphist launcher"],
    ["general", 0, "clipboardClear", "Clear clipboard history", "clipboard forget clear wipe"],
    ["general", 0, "clock24", "24-hour clock", "time format am pm"],
    ["general", 0, "units", "Units", "metric imperial celsius fahrenheit temperature"],
    ["general", 0, "location", "Weather location", "city place forecast"],
    ["general", 0, "performance", "Effects", "performance reduced standard full eco max balanced less motion game games gaming fps lag slow particles frame rate speed"],
    ["general", 0, "ecoOnPowerSaver", "Reduce effects in Power saver", "battery performance power saver profile eco slow cpu"],
    ["general", 0, "terminalReady", "Keep the terminal ready", "kitty terminal fast start background memory preload"],
    ["shortcuts", 0, "", "Keyboard shortcuts", "keys keybinds keybindings hotkeys bindings niri super"],
    ["shortcuts", 0, "", "Add a shortcut", "new keybind hotkey custom command app launch"],
    ["general", 0, "shotFolder", "Screenshots folder", "screenshot screen shot capture print picture saved pictures where clipboard"],
    ["general", 0, "recordAudio", "Screen recording sound", "record video capture screen recorder audio microphone"],
    ["general", 0, "recordCountdown", "Screen recording count in", "record video countdown 3 2 1 timer"],
    ["general", 0, "recordFolder", "Screen recordings folder", "record video saved videos where"],
    ["appearance", 0, "style", "Style", "theme look frutiger aero aqua dark evil eco vista metro dorfic zen skin"],
    ["appearance", 0, "styleWallpaper", "Change the wallpaper with the style", "theme background switch follow"],
    ["appearance", 0, "accent", "Accent colour", "colour color theme tint"],
    ["appearance", 0, "transparency", "Glass clarity", "transparency frosted blur opacity"],
    ["appearance", 0, "motion", "Animation", "motion movement reduce intensity"],
    ["about", 0, "whatsNew", "What's new", "changelog release notes version history"],
    ["appearance", 0, "wallpaperColours", "Colours from the wallpaper", "material you dynamic colour color palette match accent matugen pywal"],
    ["appearance", 0, "wallpaper", "Wallpaper", "background rotate collection gif video animated live moving mp4 webm"],
    ["appearance", 0, "wallpaperLayout", "Fit, framing and water", "water waterline underwater sea ocean fish fill fit stretch center centre tile zoom crop position wide panorama scale"],
    ["appearance", 0, "wallpaperFolder", "Wallpaper folder", "wallpapers directory images pictures background"],
    ["appearance", 0, "rotate", "Change wallpaper every", "rotate hours"],
    ["appearance", 0, "weatherReactive", "Wallpaper follows the weather", "rain snow sky"],
    ["appearance", 0, "wallpaperDaylight", "Change with the time of day", "grading night dawn dusk colour color tint"],
    ["appearance", 0, "phase", "Time of day", "dawn dusk night day golden"],
    ["windows", 0, "activeOpacity", "Focused window opacity", "transparent see-through"],
    ["windows", 0, "inactiveOpacity", "Unfocused window opacity", "transparent dim"],
    ["windows", 0, "corners", "Window corners", "radius rounded"],
    ["windows", 0, "blurInactive", "Frost unfocused windows", "blur glass"],
    ["windows", 0, "aquaAll", "Aqua look for every app", "frutiger aero theme style dark reader glass frame glow tint restyle"],
    ["windows", 0, "aquaStyle", "Aqua look palette", "colour color sky lagoon leaf aurora pearl gradient"],
    ["windows", 0, "aquaStrength", "Aqua look strength", "tint intensity amount glass"],
    ["windows", 0, "aquaPageWallpaper", "Wallpaper behind web pages", "firefox page background image aqua look"],
    ["windows", 0, "frames", "Frame around windows", "border rim outline decoration decorations focus ring edge highlight"],
    ["windows", 0, "frameWidth", "Frame width", "border thickness decoration size"],
    ["windows", 0, "frameColour", "Frame colour", "border color accent decoration gradient"],
    ["windows", 0, "shadows", "Window shadows", "shadow drop decoration"],
    ["windows", 0, "titleBars", "Apps' own title bars", "titlebar title bar decorations csd close minimise minimize maximise buttons header"],
    ["windows", 1, "gaps", "Space between windows", "gaps gap margin spacing padding"],
    ["windows", 1, "newWidth", "New windows take up", "default column width size half third full"],
    ["windows", 1, "centre", "Centre the window you're using", "center focused column middle"],
    ["windows", 1, "centreSingle", "Centre a window on its own", "center single column middle"],
    ["windows", 1, "tabs", "Stack windows as tabs", "tabbed column tab"],
    ["windows", 1, "backAndForth", "Same shortcut goes back", "workspace back and forth previous last"],
    ["windows", 1, "emptyAbove", "Empty workspace at the top", "workspaces above first"],
    ["windows", 1, "hotCorners", "Corners that open the overview", "hot corner overview mouse edge"],
    ["windows", 1, "overviewZoom", "Size of windows in the overview", "zoom workspaces"],
    ["windows", 1, "windowMotion", "Animate windows", "animation animations motion movement off disable reduce"],
    ["windows", 1, "windowSpeed", "Window animation speed", "animation faster slower slowdown"],
    ["input", 0, "focusFollows", "Focus follows the mouse", "mouse to focus hover sloppy focus pointer window click"],
    ["input", 0, "warpPointer", "Bring the pointer along", "warp mouse cursor to focus jump"],
    ["input", 0, "middlePaste", "Paste with the middle button", "primary selection clipboard middle click"],
    ["input", 0, "mouseSpeed", "Mouse speed", "pointer sensitivity cursor fast slow dpi"],
    ["input", 0, "mouseAccel", "Mouse acceleration", "pointer flat adaptive games gaming"],
    ["input", 0, "mouseScroll", "Mouse scrolling speed", "wheel scroll lines"],
    ["input", 0, "mouseNatural", "Natural scrolling (mouse)", "reverse invert direction wheel"],
    ["input", 0, "mouseLeft", "Left-handed mouse", "swap buttons primary"],
    ["input", 0, "mouseMiddle", "Middle click with both buttons", "emulation emulate"],
    ["input", 0, "hideTyping", "Hide the pointer while typing", "cursor mouse"],
    ["input", 0, "hideIdle", "Hide the pointer when it's still", "cursor mouse idle inactive"],
    ["input", 1, "touchpadSpeed", "Touchpad speed", "trackpad pointer sensitivity cursor"],
    ["input", 1, "touchpadAccel", "Touchpad acceleration", "trackpad pointer flat adaptive"],
    ["input", 1, "touchpadScroll", "Touchpad scrolling speed", "trackpad two finger scroll"],
    ["input", 1, "touchpadNatural", "Natural scrolling (touchpad)", "trackpad reverse invert direction"],
    ["input", 1, "touchpadTap", "Tap to click", "touchpad trackpad"],
    ["input", 1, "touchpadDrag", "Tap and drag", "touchpad trackpad drag drop"],
    ["input", 1, "touchpadDragLock", "Keep hold while dragging", "touchpad trackpad drag lock"],
    ["input", 1, "touchpadClick", "Right-click by pressing", "touchpad trackpad clickfinger two fingers corner button areas"],
    ["input", 1, "touchpadLeft", "Left-handed touchpad", "trackpad swap buttons"],
    ["input", 1, "touchpadMiddle", "Middle click with both buttons (touchpad)", "trackpad emulation"],
    ["input", 1, "touchpadDwt", "Ignore the touchpad while typing", "trackpad palm disable"],
    ["input", 1, "touchpadOffWithMouse", "Ignore the touchpad with a mouse", "trackpad disable external plugged"],
    ["input", 2, "keyboardLayouts", "Keyboard layouts", "language input xkb qwerty azerty qwertz dvorak colemak international"],
    ["input", 2, "layoutSwitch", "Switch keyboard layouts with", "language toggle alt shift"],
    ["input", 2, "layoutPerWindow", "Remember the layout for each window", "keyboard language"],
    ["input", 2, "capsKey", "Caps Lock key", "remap ctrl control escape compose"],
    ["input", 2, "numlock", "Num Lock on at login", "number pad numpad keypad"],
    ["input", 2, "repeatDelay", "Repeat a held key after", "keyboard delay"],
    ["input", 2, "repeatRate", "Key repeating speed", "keyboard rate"],
    ["windows", 2, "perApp", "Per-app window rules", "app opacity float border glass niri"],
    ["connections", 0, "wifi", "Wi-Fi", "wireless network internet radio"],
    ["connections", 0, "networks", "Networks", "ssid password connect wifi"],
    ["connections", 1, "bluetooth", "Bluetooth", "radio wireless"],
    ["connections", 1, "discoverable", "Visible to other devices", "discoverable bluetooth"],
    ["connections", 1, "devices", "Bluetooth devices", "pair connect headphones mouse keyboard speaker"],
    ["connections", 1, "btAutoConnect", "Reconnect devices automatically", "auto connect bluetooth"],
    ["connections", 1, "btHideUnnamed", "Hide unnamed devices", "bluetooth address"],
    ["sound", 0, "output", "Output device", "speakers headphones hdmi sink audio"],
    ["sound", 0, "volume", "Volume", "loud mute"],
    ["sound", 0, "input", "Input device", "microphone mic source"],
    ["sound", 0, "inputVolume", "Microphone volume", "mic gain"],
    ["sound", 0, "sounds", "Desktop sounds", "effects bubbles chime ui sounds"],
    ["sound", 0, "soundVolume", "Desktop sound volume", "effects loud"],
    ["sound", 0, "typingSounds", "Typing sounds", "keyboard keys click pop bubble type"],
    ["sound", 0, "typingVolume", "Typing volume", "keyboard keys click loud quiet"],
    ["display", 0, "mainScreen", "Screens", "monitor display resolution scale rotation position main second screen hdmi external refresh"],
    ["display", 0, "brightness", "Brightness", "screen backlight dim"],
    ["display", 0, "nightLight", "Night light", "night light blue light filter warm orange redshift wlsunset eyes"],
    ["display", 0, "nightSchedule", "Night light schedule", "sunset sunrise times always automatic"],
    ["display", 0, "nightTemp", "Night light warmth", "temperature kelvin warm orange"],
    ["display", 0, "lockAfter", "Lock after", "idle timeout screen lock minutes"],
    ["display", 0, "screenOff", "Turn the screen off after", "idle dpms monitor display off blank timeout"],
    ["display", 0, "suspendAfter", "Sleep after", "idle suspend sleep timeout"],
    ["display", 0, "keepAwake", "Keep awake", "caffeine inhibit idle no sleep"],
    ["display", 0, "batteryWarn", "Warn when the battery is low", "battery low warning critical power percent charge"],
    ["display", 0, "sessionCountdown", "Countdown before restart and shut down", "power menu shutdown reboot logout confirm timer seconds"],
    ["display", 0, "lockNow", "Lock now", "lock screen"],
    ["desktop", 0, "gadgets", "Show gadgets", "widgets desktop hide"],
    ["desktop", 0, "studio", "Gadget Studio", "add remove custom gadget widget json export import"],
    ["desktop", 1, "pets", "Desktop pets", "jellyfish fish frog penguin cat butterfly robot"],
    ["desktop", 2, "worldClocks", "World clocks", "time zone cities"],
    ["dock", 0, "barPosition", "Bar position", "top bottom panel taskbar move"],
    ["dock", 0, "barShape", "Bar type", "floating attached framed frame edge width panel shape"],
    ["dock", 0, "barCorners", "Curved corners", "outer corners round curve rounded screen edge"],
    ["dock", 0, "barFrame", "Frame width", "framed frame border thickness"],
    ["dock", 0, "barOrb", "The AQUA orb", "orb start button launcher big"],
    ["dock", 0, "barWidgets", "Bar widgets", "widgets modules wifi bluetooth taskbar clock tray microphone brightness battery layout arrange left centre center right"],
    ["dock", 0, "controlItems", "Arrange the control center", "control center centre panel side bar sidebar tiles toggles edit customize customise add remove resize move quick settings"],
    ["dock", 0, "dockEnabled", "Show the dock", "dock remove disable off no dock"],
    ["dock", 0, "barRoundness", "Bar roundness", "round rounded corners radius square pill"],
    ["dock", 0, "barSize", "Bar height", "compact tall size thin thick density"],
    ["dock", 0, "barAutoHide", "Hide the bar", "auto hide autohide reveal"],
    ["dock", 0, "dockAutoHide", "Hide the dock", "auto hide autohide reveal"],
    ["dock", 0, "pinned", "Pinned apps", "dock favourites favorites launcher"],
    ["display", 0, "lockTest", "Test your password", "lock screen unlock pam check password try"],
    ["about", 0, "about", "About AQUA", "version credits licence noctalia"],
    ["about", 0, "updates", "Updates", "update version release check upgrade rollback channel main"],
    ["about", 0, "autoUpdate", "Update by itself", "automatic auto update install unattended"]
];

function search(q) {
    q = (q || "").trim().toLowerCase();
    if (!q) return [];
    var words = q.split(/\s+/);
    var out = [];
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        var hay = (e[3] + " " + e[4]).toLowerCase();
        var ok = true, score = 0;
        for (var w = 0; w < words.length; w++) {
            var at = hay.indexOf(words[w]);
            if (at < 0) { ok = false; break; }
            score += at === 0 ? 3 : e[3].toLowerCase().indexOf(words[w]) >= 0 ? 2 : 1;
        }
        if (ok) out.push({ page: e[0], sub: e[1], key: e[2], label: e[3], score: score });
    }
    out.sort(function (a, b) { return b.score - a.score; });
    return out.slice(0, 12);
}

function page(id) {
    for (var i = 0; i < pages.length; i++) if (pages[i].id === id) return pages[i];
    return pages[0];
}
