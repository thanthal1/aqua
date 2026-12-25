// The control center's catalogue: what settings.controlItems may hold.
// control/ControlItem.qml draws each; the panel's edit mode arranges them.
//   sizes   the ones it can have, of the panel's four columns:
//           s = one (a glyph and a short name), m = two, w = the full width
//   size    the one it starts with      block   a panel rather than a tile
.pragma library

var list = [
    { id: "wifi",          t: "Wi-Fi",           g: "󰖩", sizes: "smw", size: "m" },
    { id: "bluetooth",     t: "Bluetooth",       g: "󰂯", sizes: "smw", size: "m" },
    { id: "dnd",           t: "Do not disturb",  g: "󰂚", sizes: "smw", size: "m" },
    { id: "sounds",        t: "Sounds",          g: "󰋋", sizes: "smw", size: "m" },
    { id: "power",         t: "Power mode",      g: "󰾅", sizes: "smw", size: "m" },
    { id: "gadgets",       t: "Gadgets",         g: "󰖲", sizes: "smw", size: "m" },
    { id: "effects",       t: "Reduced effects", g: "󰊴", sizes: "smw", size: "w" },
    { id: "nightLight",    t: "Night light",     g: "󰖔", sizes: "smw", size: "m" },
    { id: "keepAwake",     t: "Keep awake",      g: "󰅶", sizes: "smw", size: "m" },
    { id: "screenshot",    t: "Screenshot",      g: "󰄀", sizes: "smw", size: "m" },
    { id: "record",        t: "Record screen",   g: "󰕧", sizes: "smw", size: "m" },
    { id: "volume",        t: "Volume",          g: "󰕾", sizes: "mw",  size: "w", block: true },
    { id: "brightness",    t: "Brightness",      g: "󰃠", sizes: "mw",  size: "w", block: true },
    { id: "media",         t: "Now playing",     g: "󰝚", sizes: "w",   size: "w", block: true },
    { id: "notifications", t: "Notifications",   g: "󰂚", sizes: "w",   size: "w", block: true },
    // not there until you add them
    { id: "microphone",    t: "Microphone",      g: "󰍬", sizes: "smw", size: "m", extra: true },
    { id: "wallpaper",     t: "Next wallpaper",  g: "󰸉", sizes: "smw", size: "m", extra: true },
    { id: "clipboard",     t: "Clipboard",       g: "󰅌", sizes: "smw", size: "m", extra: true }
]

function byId(id) {
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
    return null
}
function standard() { return list.filter(function (x) { return !x.extra }).map(function (x) { return { cid: x.id, size: x.size } }) }

// Saved as "wifi" or "wifi:s" (a size other than its usual one). An empty
// list is AQUA's own arrangement; "none" is one you emptied yourself.
function parse(saved) {
    if (!saved || !saved.length) return standard()
    var out = [], seen = {}
    for (var i = 0; i < saved.length; i++) {
        var p = String(saved[i]).split(":"), it = byId(p[0])
        if (!it || seen[p[0]]) continue
        seen[p[0]] = true
        out.push({ cid: p[0], size: p[1] && it.sizes.indexOf(p[1]) >= 0 ? p[1] : it.size })
    }
    return out
}
function format(rows) {
    var write = function (r) { return r.size === byId(r.cid).size ? r.cid : r.cid + ":" + r.size }
    var out = rows.map(write)
    if (out.join() === standard().map(write).join()) return []
    return out.length ? out : ["none"]
}
