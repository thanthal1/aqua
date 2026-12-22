pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Turns the window settings (Config.data.windows + appRules) into niri
// window-rules and writes them to ~/.config/niri/aqua-rules.kdl, which
// aqua.kdl includes. niri reloads its config when the file changes, so a
// slider in the Control Center restyles windows live.
Singleton {
    id: wr
    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/niri/aqua-rules.kdl"

    function rx(appId) { return "^" + appId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "$" }
    // niri wants floats for opacity and saturation: always write a decimal
    // point ("1.0", never "1"), or niri rejects the whole config
    function num(v) { const t = (Math.round(v * 100) / 100).toString(); return t.indexOf(".") < 0 ? t + ".0" : t }

    function apply(o, key, v) {
        const r = Object.assign({}, Config.data.appRules)
        const cur = Object.assign({}, r[o] || {})
        if (v === undefined) delete cur[key]; else cur[key] = v
        if (Object.keys(cur).length) r[o] = cur; else delete r[o]
        Config.set("appRules", r)
    }
    // ── The Aqua look ────────────────────────────────────────────────────
    // An opt-in restyle for any app, the way Dark Reader is an opt-in
    // restyle for websites: a sky-to-leaf gradient frame, a coloured glow,
    // the same gradient painted *behind* the window so it shows through as
    // tinted glass, and a saturated, lightly grained frost. niri can't
    // shade a window's own pixels, so the app's content keeps its colours;
    // everything around and behind it turns Aqua.
    readonly property var styles: ({
        sky:    { name: "Sky",    a: "#8FE3FF", b: "#C8F59A", glow: "#49C8FF" },
        lagoon: { name: "Lagoon", a: "#2FD0EA", b: "#6BE3B5", glow: "#25CFC4" },
        leaf:   { name: "Leaf",   a: "#B4F27E", b: "#3CC79A", glow: "#6FDC5C" },
        aurora: { name: "Aurora", a: "#86B4FF", b: "#9CF2D8", glow: "#8E9CFF" },
        pearl:  { name: "Pearl",  a: "#F2FCFF", b: "#93DAFF", glow: "#BEEBFF" },
        ember:  { name: "Ember",  a: "#FF8A5C", b: "#FF3B2F", glow: "#FF5A1A" },
        graphite: { name: "Graphite", a: "#3A3A3A", b: "#A4C400", glow: "#A4C400" },
        amber:  { name: "Amber",  a: "#FFD2A8", b: "#FF6A13", glow: "#FF8A3D" }
    })
    readonly property var styleIds: ["sky", "lagoon", "leaf", "aurora", "pearl", "ember", "graphite", "amber"]

    // does this app get the look? Its own setting wins; otherwise "every app"
    function aquaOn(appId) {
        const r = rule(appId)
        return r.aqua !== undefined ? r.aqua === true : Config.data.windows.aquaAll
    }
    function setAqua(appId, on) { apply(appId, "aqua", on === Config.data.windows.aquaAll ? undefined : on) }
    function toggleAqua(appId) { if (appId) setAqua(appId, !aquaOn(appId)); return aquaOn(appId) }

    // AQUA's own windows (Settings, Gadget Studio) are styled in aqua.kdl
    function isShell(appId) { return /(^|\.)(noctalia-qs|quickshell)$/.test(appId || "") }
    // what the app's windows really get when focused
    // strength: the app's own, else the default. It sets how far the look
    // goes, in three stages (scripts/aqua-look.py uses the same levels):
    //   0–30% Tint       accents only: links, selection, controls, a light wash
    //   40–60% Restyle   the full Frutiger palette inside the app
    //   70–100% Full     everything recoloured, plus AQUA's rounded font
    function strengthOf(appId) {
        const r = rule(appId)
        return r.aquaStrength !== undefined ? r.aquaStrength : Config.data.windows.aquaStrength
    }
    function levelOf(k) { return Math.round(Math.max(0, Math.min(1, k)) * 10) }
    function stageName(k) { const l = levelOf(k); return l <= 3 ? "Tint" : l <= 6 ? "Restyle" : "Full Aqua" }
    function effectiveOpacity(appId) {
        const r = rule(appId)
        if (r.opacity !== undefined) return r.opacity
        if (aquaOn(appId)) return Math.round((1 - 0.4 * strengthOf(appId)) * 100) / 100
        return Config.data.windows.activeOpacity
    }
    // the palette an app should be launched with (its desktop id or
    // window class is its niri app-id), or "" when its look is off
    function lookForEntry(entry) {
        if (!entry) return null
        for (const id of [entry.id, entry.startupClass]) {
            if (!id || !aquaOn(id)) continue
            const l = levelOf(strengthOf(id))
            return { theme: "AquaLook-" + (rule(id).aquaStyle || Config.data.windows.aquaStyle) + "-" + l, light: l >= 4 }
        }
        return null
    }
    function appName(appId) { const e = Apps.byId(appId); return e && e.name ? e.name : appId }

    function hex2(v) { return ("0" + Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16)).slice(-2) }
    function aquaBody(styleId, strength, withOpacity) {
        const st = styles[styleId] || styles.sky
        const k = Math.max(0, Math.min(1, strength))
        const fill = hex2(0.80 + 0.15 * k), dim = hex2(0.60 + 0.25 * k)
        const b = [
            "    draw-border-with-background true",
            "    border {", "        on", "        width 4",
            "        active-gradient from=\"" + st.a + fill + "\" to=\"" + st.b + fill + "\" angle=160 relative-to=\"window\" in=\"oklch shorter hue\"",
            "        inactive-gradient from=\"" + st.a + dim + "\" to=\"" + st.b + dim + "\" angle=160 relative-to=\"window\" in=\"oklch shorter hue\"",
            "    }",
            // a white specular rim outside the colour, bright at the top and
            // fading down the sides, like the edge of a sheet of Aero glass
            "    focus-ring {", "        on", "        width 2",
            "        active-gradient from=\"#FFFFFFEE\" to=\"#FFFFFF22\" angle=180 relative-to=\"window\"",
            "        inactive-gradient from=\"#FFFFFFA0\" to=\"#FFFFFF10\" angle=180 relative-to=\"window\"",
            "    }",
            "    shadow {", "        on", "        softness " + Math.round(40 + 30 * k), "        spread " + Math.round(3 + 5 * k),
            "        offset x=0 y=6",
            "        color \"" + st.glow + hex2(0.45 + 0.35 * k) + "\"",
            "        inactive-color \"" + st.glow + hex2(0.20 + 0.20 * k) + "\"", "    }",
            "    background-effect {", "        blur true", "        saturation " + num(1.2 + 0.8 * k), "        noise " + num(0.02 + 0.03 * k), "    }"
        ]
        if (withOpacity) b.push("    opacity " + num(1 - 0.4 * k))
        return b
    }

    function reset(appId) { const r = Object.assign({}, Config.data.appRules); delete r[appId]; Config.set("appRules", r) }
    function rule(appId) { return Config.data.appRules[appId] || {} }

    readonly property string text: {
        const w = Config.data.windows
        const out = ["// Generated by AQUA from ~/.config/aqua/settings.json (Control Center → Windows).",
                     "// Edits here are overwritten; change the settings instead.", ""]
        out.push("window-rule {")
        out.push("    geometry-corner-radius " + Math.round(w.cornerRadius))
        out.push("    clip-to-geometry true")
        if (w.activeOpacity < 0.995) out.push("    opacity " + num(w.activeOpacity))
        out.push("}", "")
        out.push("window-rule {", "    match is-active=false", "    opacity " + num(w.inactiveOpacity))
        if (w.blurInactive) out.push("    background-effect {", "        blur true", "    }")
        out.push("}", "")
        const rules = Config.data.appRules || {}
        // "every app": one rule, with the apps you switched off excluded
        if (w.aquaAll) {
            out.push("// Aqua look: every app (" + (styles[w.aquaStyle] || styles.sky).name + ")", "window-rule {")
            out.push("    exclude title=\"^AQUA \"")
            for (const id of Object.keys(rules).sort()) if (rules[id].aqua === false) out.push("    exclude app-id=r#\"" + rx(id) + "\"#")
            out.push(...aquaBody(w.aquaStyle, w.aquaStrength, true), "}", "")
        }
        for (const id of Object.keys(rules).sort()) {
            const r = rules[id]
            const m = "    match app-id=r#\"" + rx(id) + "\"#"
            const body = []
            // the app's own look: when it's switched on here, or it has its
            // own palette while "every app" is on
            if (r.aqua === true || (w.aquaAll && r.aqua !== false && (r.aquaStyle || r.aquaStrength !== undefined)))
                body.push(...aquaBody(r.aquaStyle || w.aquaStyle, strengthOf(id), r.opacity === undefined))
            if (r.opacity !== undefined) body.push("    opacity " + num(r.opacity))
            if (r.blur !== undefined && !body.length) body.push("    background-effect {", "        blur " + (r.blur ? "true" : "false"), "    }")
            if (r.floating !== undefined) body.push("    open-floating " + (r.floating ? "true" : "false"))
            if (r.noBorder) body.push("    border {", "        off", "    }")
            if (body.length) out.push("// " + id + (r.aqua === true ? " (Aqua look)" : ""), "window-rule {", m, ...body, "}", "")
            if (r.inactiveOpacity !== undefined)
                out.push("window-rule {", m + " is-active=false", "    opacity " + num(r.inactiveOpacity), "}", "")
        }
        return out.join("\n")
    }

    // write only when it really changed, debounced so dragging a slider
    // doesn't make niri reparse its config 60 times a second
    onTextChanged: { writer.restart(); recolour.restart() }
    // the web stylesheet also depends on these, which don't touch the rules
    readonly property var pageInputs: [Config.data.windows.aquaPageWallpaper, Config.data.wallpaper, Config.data.wallpaperColours, JSON.stringify(Config.data.wallColours)]
    onPageInputsChanged: recolour.restart()

    // the inside of apps: GTK and Kvantum themes, Firefox pages, terminal
    // colours (scripts/aqua-look.py reads the same settings)
    Timer { id: recolour; interval: 600; onTriggered: { if (lookProc.running) recolour.restart(); else lookProc.running = true } }
    Process {
        id: lookProc
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/aqua-look.py", "--quiet"]
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("aqua-look:", text.trim()) }
    }
    // A bad rules file makes niri reject its whole config, so at the next
    // login niri runs without AQUA (no shell, no keybinds). New rules are
    // written next to the real file, checked with `niri validate`, and only
    // then moved into place.
    property string written: ""
    Timer { id: writer; interval: 350; onTriggered: if (wr.text !== wr.written) staged.setText(wr.text) }
    FileView {
        id: staged; path: wr.path + ".new"; printErrors: false
        onSaved: { check.text = wr.text; check.running = true }
    }
    Process {
        id: check
        property string text: ""
        command: ["sh", "-c", "niri validate -c \"$1\" >/dev/null 2>&1 && mv -f \"$1\" \"$2\"", "sh", wr.path + ".new", wr.path]
        onExited: code => {
            if (code === 0) { wr.written = check.text; return }
            console.warn("WindowRules: niri rejected the new window rules; keeping the previous ones")
            Quickshell.execDetached(["notify-send", "-a", "AQUA", "-u", "critical", "Window rules not applied",
                                     "niri rejected the new rules, so the previous ones stay. The rejected file is " + wr.path + ".new"])
        }
    }
    Component.onCompleted: { writer.restart(); recolour.restart() }
}
