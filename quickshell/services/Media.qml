pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The "current" media player: the one playing, else the first one around.
Singleton {
    id: m
    readonly property var players: Mpris.players.values
    readonly property var player: {
        for (const p of players) if (p.isPlaying) return p
        return players.length ? players[0] : null
    }
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player ? (player.trackTitle || player.identity || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string album: player ? (player.trackAlbum || "") : ""
    readonly property string art: player ? (player.trackArtUrl || "") : ""
    function toggle() { if (player && player.canTogglePlaying) player.togglePlaying() }
    function next() { if (player && player.canGoNext) player.next() }
    function prev() { if (player && player.canGoPrevious) player.previous() }
}
