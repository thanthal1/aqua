// The bar's widget catalogue: what settings.bar.left / center / right may
// hold. bar/BarWidget.qml draws each; Settings › Bar & dock arranges them.
.pragma library

var list = [
    { id: "workspaces",    t: "Workspaces",        g: "󰕰", d: "Glowing spheres; scroll to switch" },
    { id: "window",        t: "Window title",      g: "󰖯", d: "The focused window's icon and title" },
    { id: "taskbar",       t: "Taskbar",           g: "󰕮", d: "Open apps on this screen; click to switch" },
    { id: "clock",         t: "Clock & weather",   g: "󰥔", d: "Time, date and weather; click for the calendar" },
    { id: "media",         t: "Now playing",       g: "󰝚", d: "What's playing, with a spectrum; click to pause" },
    { id: "tray",          t: "System tray",       g: "󰀻", d: "Apps' tray icons" },
    { id: "recording",     t: "Recording",         g: "󰑊", d: "Shows while recording the screen; click to stop" },
    { id: "network",       t: "Wi-Fi",             g: "󰖩", d: "Click for networks" },
    { id: "bluetooth",     t: "Bluetooth",         g: "󰂯", d: "Click for devices; right-click turns it on or off" },
    { id: "volume",        t: "Volume",            g: "󰕾", d: "Click mutes, scroll changes it" },
    { id: "microphone",    t: "Microphone",        g: "󰍬", d: "Click mutes, scroll changes it" },
    { id: "brightness",    t: "Brightness",        g: "󰃠", d: "Scroll changes it" },
    { id: "battery",       t: "Battery",           g: "󰁹", d: "Liquid battery capsule (laptops)" },
    { id: "nightLight",    t: "Night light",       g: "󰖔", d: "Click turns it on or off" },
    { id: "keepAwake",     t: "Keep awake",        g: "󰅶", d: "Click turns it on or off" },
    { id: "powerProfile",  t: "Power mode",        g: "󰾅", d: "The computer's own speed: Power saver, Balanced, Performance" },
    { id: "system",        t: "CPU & memory",      g: "󰍛", d: "How busy the computer is" },
    { id: "notifications", t: "Notifications",     g: "󰂚", d: "Unread count; right-click for Do not disturb" },
    { id: "screenshot",    t: "Screenshot",        g: "󰄀", d: "Opens the capture bar" },
    { id: "launcher",      t: "Launcher button",   g: "󰀻", d: "A small orb that opens the launcher" },
    { id: "power",         t: "Power",             g: "󰐥", d: "The power menu" },
    { id: "control",       t: "Control centre",    g: "󰕮", d: "The control centre orb" },
    { id: "keyboard",      t: "Keyboard",          g: "󰌌", d: "The layout you type in (click for the next), and Caps Lock. Hidden with one layout and Caps Lock off" }
]

function byId(id) {
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
    return null
}
