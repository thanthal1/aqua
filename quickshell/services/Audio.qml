pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    id: a
    readonly property var sink: Pipewire.ready ? Pipewire.defaultAudioSink : null
    readonly property var source: Pipewire.ready ? Pipewire.defaultAudioSource : null
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    readonly property string glyph: muted || volume < 0.01 ? "󰝟" : volume < 0.34 ? "󰕿" : volume < 0.67 ? "󰖀" : "󰕾"
    signal changed()

    function setVolume(v) {
        if (!sink || !sink.audio) return
        sink.audio.muted = false
        sink.audio.volume = Math.max(0, Math.min(1.5, v))
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }

    // device lists and switching (as noctalia's AudioService does it)
    readonly property var sinks: Pipewire.ready ? Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && n.audio && n.name !== "quickshell") : []
    readonly property var sources: Pipewire.ready ? Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink && n.audio && n.name.indexOf(".monitor") < 0) : []
    readonly property real inputVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool inputMuted: source && source.audio ? source.audio.muted : false
    // "Alder Lake PCH-P High Definition Audio Controller Speaker" → "Speaker"
    function label(node) {
        if (!node) return ""
        const d = node.description || node.nickname || node.name
        const m = d.match(/(?:Audio Controller|Audio Device)\s+(.+)$/)
        return (m ? m[1] : d).replace(/\s*\(Stereo\)$/, "")
    }
    function setSink(node) { if (Pipewire.ready) Pipewire.preferredDefaultAudioSink = node }
    function setSource(node) { if (Pipewire.ready) Pipewire.preferredDefaultAudioSource = node }
    function setInputVolume(v) { if (source && source.audio) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1.5, v)) } }
    function toggleInputMute() { if (source && source.audio) source.audio.muted = !source.audio.muted }

    PwObjectTracker { objects: [a.sink, a.source] }
    PwObjectTracker { objects: a.sinks.concat(a.sources) }

    // ── per-app volume: the apps playing sound right now ────────────────
    // (a node's properties arrive only once it's tracked, so track every stream)
    readonly property var streams: Pipewire.ready ? Pipewire.nodes.values.filter(n => n.isStream && n.audio) : []
    PwObjectTracker { objects: a.streams }
    readonly property var apps: streams.filter(n => {
        const p = n.properties || {}
        return p["media.class"] === "Stream/Output/Audio" && !p["node.virtual"]
            && n.name !== "quickshell" && n.name !== "aqua-typing" && n.name !== "aqua-sound" && p["application.name"] !== "Quickshell"
    })
    function appName(n) {
        const p = n.properties || {}
        return p["application.name"] || n.description || n.nickname || n.name || "App"
    }
    function appIcon(n) {
        const p = n.properties || {}
        const id = p["application.icon-name"] || p["application.process.binary"] || p["application.name"] || ""
        return AppIcons.icon(id.toLowerCase())
    }
    function setAppVolume(n, v) { if (n && n.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(1.5, v)) } }
    function toggleAppMute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted }
    onVolumeChanged: changed()
    onMutedChanged: changed()
}
