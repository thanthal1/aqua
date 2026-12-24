import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.components

// AquaPod: a glossy pebble of a music player. Moulded blue plastic, a
// white bezel round a cushion-shaped dot-matrix LCD (time, live spectrum,
// scrolling track), transport keys down the left curve, volume on the
// right, and a green LED that glows while something plays. Drives any
// MPRIS player; with none running, Play opens Strawberry.
Gadget {
    id: g
    name: "music"
    width: 390; height: 236
    glass: false
    readonly property var pl: Media.player
    property real pos: 0
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: g.visible && g.pl !== null && !Ui.desktopCovered
        onTriggered: { if (g.pl) { g.pl.positionChanged(); g.pos = g.pl.position || 0 } }
    }
    function mmss(s) { s = Math.max(0, Math.floor(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") }

    AeroBody {
        id: shell
        anchors.fill: parent
        kind: "pebble"
        color: Theme.mix(Theme.accent, Theme.ocean, 0.45)
        light: Qt.lighter(Theme.accent, 1.6)
        specularHeight: 0.40
        specularInset: 0.09

        // embossed maker's mark in the belly
        Text {
            x: (parent.width - width) / 2; y: parent.height * 0.80
            text: "AQUAPOD"
            font.family: Theme.fontDisplay; font.weight: Font.Black; font.pixelSize: 11; font.letterSpacing: 3
            color: Theme.alpha(Theme.text, 0.28)
            style: Text.Sunken; styleColor: Qt.rgba(0, 0.1, 0.3, 0.35)
        }

        AeroLcd {
            id: lcd
            x: parent.width * 0.215; y: parent.height * 0.11
            width: parent.width * 0.57; height: parent.height * 0.55
            cushion: 0.7; radius: Theme.r(18); bezel: 7; cell: 2.0; pad: 9

            // status row
            LcdText { col: 1; row: 0; text: Media.playing ? "♬ PLAY" : g.pl ? "‖ PAUSE" : "■ STOP"; level: 0.85 }
            LcdText { col: lcd.cols - dotsWide - 1; row: 0; level: 0.85
                text: (Audio.muted ? "MUTE" : "VOL " + Math.round(Audio.volume * 100)) + " ⌁" }
            // play state + big time
            LcdText { col: 1; row: 13; text: Media.playing ? "▶" : g.pl ? "‖" : "■" }
            LcdText { col: 9; row: 10; px: 2; text: g.mmss(g.pos) }
            Spectrum {
                x: 70 * lcd.cell; y: 9 * lcd.cell
                width: (lcd.cols - 71) * lcd.cell; height: 15 * lcd.cell
                bars: 12; gap: lcd.cell; onDesktop: true
            }
            // what's playing it
            LcdText { col: 1; row: 28; level: 0.45
                text: g.pl ? ((g.pl.identity || "PLAYER") + " " + (g.pl.length > 0 ? g.mmss(g.pl.length) : "--:--") + " STEREO") : "NO PLAYER 44KHZ" }
            LcdMarquee {
                col: 1; row: 39; cols: lcd.cols - 2
                text: g.pl ? ((Media.title || "UNKNOWN") + (Media.artist ? " - " + Media.artist : "")) : "AQUA PLAYER - PRESS PLAY"
            }
        }

        // transport keys down the left curve
        AeroButton { width: 34; height: 34; x: parent.width * 0.105 - 17; y: parent.height * 0.36 - 17
            glyph: Media.playing ? "󰏤" : "󰐊"; lit: Media.playing
            onClicked: g.pl ? Media.toggle() : Quickshell.execDetached(["strawberry"]) }
        AeroButton { width: 30; height: 30; x: parent.width * 0.145 - 15; y: parent.height * 0.545 - 15
            glyph: "󰒭"; onClicked: Media.next() }
        AeroButton { width: 30; height: 30; x: parent.width * 0.195 - 15; y: parent.height * 0.715 - 15
            glyph: "󰒮"; onClicked: Media.prev() }
        // volume on the right
        AeroButton { width: 34; height: 34; x: parent.width * 0.895 - 17; y: parent.height * 0.36 - 17
            glyph: "󰐕"; onClicked: Audio.setVolume(Math.min(1, Audio.volume + 0.05)) }
        AeroButton { width: 30; height: 30; x: parent.width * 0.855 - 15; y: parent.height * 0.545 - 15
            glyph: "󰍴"; onClicked: Audio.setVolume(Math.max(0, Audio.volume - 0.05)) }
        AeroLed { x: parent.width * 0.80 - 4.5; y: parent.height * 0.71 - 4.5; on: Media.playing; blink: false }
    }
}
