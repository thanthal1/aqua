import QtQuick
import QtQuick.Effects
import QtQuick.Window
import QtMultimedia

// A wallpaper laid out on its screen, the way `layout` says:
//   fill     cover the screen; x/y say which part stays in view, zoom crops in
//   fit      the whole picture, on a blurred copy of itself; zoom enlarges it
//   stretch  squeezed to the screen's shape
//   center   at its own size, on a blurred copy of itself
//   tile     repeated at its own size (a video fills instead)
// x and y (0–1) place the picture in whatever room there is: 0.5 is centred.
//
// It can be a picture, an animation (GIF, animated WebP) or a video (always
// silent, looping). `kind` says which; left empty, the file's extension does
// (a .webp is taken as a still unless the caller says "animated").
// Used by the desktop, the lock screen and the framing editor in Settings.
Item {
    id: w
    property url source
    property var layout: ({})
    property string kind: ""
    // animations and videos move only while this is true
    property bool playing: true
    property bool asynchronous: true
    // a still picture is decoded no bigger than this (a panorama keeps its height)
    property real decodeMax: Math.ceil(Math.max(width, height) * 2.5)
    // backdrop for fit and center: false where something else fills behind
    property bool backdrop: true

    readonly property string path: source.toString()
    readonly property string shownKind: kind
        || (/\.(mp4|webm|mkv|mov|m4v|avi|ogv)(\?.*)?$/i.test(path) ? "video"
            : /\.gif(\?.*)?$/i.test(path) ? "animated" : "still")
    readonly property bool isVideo: shownKind === "video"
    readonly property bool isAnimated: shownKind === "animated"
    readonly property string fit: {
        const f = layout && layout.fit ? layout.fit : "fill"
        return f === "tile" && isVideo ? "fill" : f
    }
    readonly property real fx: layout && layout.x !== undefined ? layout.x : 0.5
    readonly property real fy: layout && layout.y !== undefined ? layout.y : 0.5
    readonly property real zoom: layout && layout.zoom ? layout.zoom : 1
    readonly property int status: isVideo ? (player.mediaStatus === MediaPlayer.InvalidMedia ? Image.Error
                                             : natural.width > 1 ? Image.Ready : Image.Loading)
                                  : isAnimated ? anim.status : img.status
    readonly property bool ready: status === Image.Ready
    // the picture's own size, in pixels
    readonly property size natural: {
        if (isVideo) {
            const r = player.metaData.value(MediaMetaData.Resolution)
            if (r && r.width > 0) return Qt.size(r.width, r.height)
            return Qt.size(Math.max(1, vout.sourceRect.width), Math.max(1, vout.sourceRect.height))
        }
        const it = isAnimated ? anim : img
        return Qt.size(Math.max(1, it.implicitWidth), Math.max(1, it.implicitHeight))
    }
    readonly property real dpr: Screen.devicePixelRatio || 1
    readonly property bool ownSize: fit === "center" || fit === "tile"
    readonly property bool fills: fit === "stretch" || fit === "tile"
    // its shown size before x/y place it
    readonly property real scaleTo: {
        const iw = natural.width, ih = natural.height
        if (fit === "fit") return Math.min(width / iw, height / ih) * zoom
        if (fit === "center") return zoom / dpr
        return Math.max(width / iw, height / ih) * zoom
    }
    // where the picture is on the screen
    readonly property rect pic: fills ? Qt.rect(0, 0, width, height)
        : Qt.rect((width - natural.width * scaleTo) * fx, (height - natural.height * scaleTo) * fy, natural.width * scaleTo, natural.height * scaleTo)
    clip: true

    // the blurred copy behind fit and center: the picture itself, shrunk,
    // stretched to cover and blurred (live for animations and videos)
    Item {
        anchors.fill: parent
        visible: w.backdrop && (w.fit === "fit" || w.fit === "center") && w.ready
        ShaderEffectSource {
            id: copy
            sourceItem: w.isVideo ? vout : w.isAnimated ? anim : img
            textureSize: Qt.size(320, 200)
            live: w.isVideo || w.isAnimated
            hideSource: false
            visible: false
            readonly property real k: Math.max(w.width / w.natural.width, w.height / w.natural.height)
            width: w.natural.width * k; height: w.natural.height * k
            anchors.centerIn: parent
        }
        MultiEffect {
            anchors.fill: copy
            source: copy
            blurEnabled: true; blur: 1.0; blurMax: 40
            brightness: -0.18; saturation: 0.1
            autoPaddingEnabled: false
        }
    }

    Image {
        id: img
        visible: !w.isVideo && !w.isAnimated
        source: visible ? w.source : ""
        asynchronous: w.asynchronous
        cache: false
        smooth: true
        fillMode: w.fit === "tile" ? Image.Tile : Image.Stretch
        // tile and center want the picture's own pixels; the rest a capped decode
        sourceSize: w.ownSize ? undefined : Qt.size(w.decodeMax, w.decodeMax)
        width: w.fills ? w.width : w.natural.width * w.scaleTo
        height: w.fills ? w.height : w.natural.height * w.scaleTo
        x: w.fills ? 0 : (w.width - width) * w.fx
        y: w.fills ? 0 : (w.height - height) * w.fy
    }
    AnimatedImage {
        id: anim
        visible: w.isAnimated
        source: visible ? w.source : ""
        asynchronous: w.asynchronous
        cache: false
        smooth: true
        playing: w.playing
        fillMode: w.fit === "tile" ? Image.Tile : Image.Stretch
        width: w.fills ? w.width : w.natural.width * w.scaleTo
        height: w.fills ? w.height : w.natural.height * w.scaleTo
        x: w.fills ? 0 : (w.width - width) * w.fx
        y: w.fills ? 0 : (w.height - height) * w.fy
    }
    MediaPlayer {
        id: player
        source: w.isVideo ? w.source : ""
        loops: MediaPlayer.Infinite
        videoOutput: vout
        // no audioOutput: a wallpaper is silent
        onSourceChanged: w.syncPlay()
        onMediaStatusChanged: if (mediaStatus === MediaPlayer.LoadedMedia) w.syncPlay()
    }
    function syncPlay() {
        if (!isVideo) { player.stop(); return }
        if (playing) player.play(); else player.pause()
    }
    onPlayingChanged: syncPlay()
    VideoOutput {
        id: vout
        visible: w.isVideo
        fillMode: VideoOutput.Stretch
        width: w.fills ? w.width : w.natural.width * w.scaleTo
        height: w.fills ? w.height : w.natural.height * w.scaleTo
        x: w.fills ? 0 : (w.width - width) * w.fx
        y: w.fills ? 0 : (w.height - height) * w.fy
    }
}
