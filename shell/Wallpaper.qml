import Quickshell
import Quickshell.Wayland
import QtQuick
import "palette.js" as P
// Photo wallpaper. Fills the whole output (anchors on all edges, ignores other windows' exclusive zones),
// decoded at the output's physical pixel size, with an automatic dim in dark mode.
// "plain" (or a missing file) shows a solid theme color: there are no drawn shapes any more.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "aether-wallpaper"
    color: Theme.bg
    readonly property bool isPhoto: Settings.wallpaper.charAt(0) === "/"
    readonly property real dpr: screen ? screen.devicePixelRatio : 1
    // Fallback chain: chosen photo -> bundled default.jpg -> solid theme color (never a blank/black screen).
    readonly property string fallbackPhoto: "/usr/share/backgrounds/aether/default.jpg"
    property bool useFallback: false
    readonly property real decodeK: win.width * win.dpr > 2560 ? 2560 / (win.width * win.dpr) : 1   // RAM: decode at most 2560 px wide
    readonly property string shown: win.isPhoto && !useFallback ? Settings.wallpaper : fallbackPhoto
    readonly property bool wantsPhoto: win.isPhoto || Settings.wallpaper !== "plain"   // anything but an explicit "plain" shows a photo
    Connections { target: Settings; function onWallpaperChanged() { win.useFallback = false } }

    Image {
        id: img
        anchors.fill: parent
        visible: win.wantsPhoto
        asynchronous: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        source: win.wantsPhoto ? "file://" + win.shown : ""
        onStatusChanged: if (status === Image.Error && !win.useFallback && win.isPhoto && win.shown !== win.fallbackPhoto) win.useFallback = true
        sourceSize: win.width > 0 ? Qt.size(Math.round(win.width * win.dpr * win.decodeK), Math.round(win.height * win.dpr * win.decodeK)) : Qt.size(0, 0)
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Motion.slow; easing.type: Easing.OutQuad } }
    }
    // automatic dim: keeps text and the dock readable on bright photos in dark mode
    Rectangle { anchors.fill: parent; visible: img.visible; color: "#0A0C1A"; opacity: Theme.dark && Settings.wallpaperDim ? 0.34 : 0.0 }

    // Optional: derive a curated accent from the photo (average color -> nearest of the 8 accents).
    Canvas {
        id: cv
        width: 16
        height: 16
        visible: false
        property string src: win.isPhoto && Settings.accentFromWallpaper ? "file://" + Settings.wallpaper : ""
        onSrcChanged: if (src) loadImage(src)
        onImageLoaded: requestPaint()
        onPaint: {
            if (!src || !isImageLoaded(src)) return
            var c = getContext("2d")
            c.drawImage(src, 0, 0, 16, 16)
            var d = c.getImageData(0, 0, 16, 16).data, r = 0, g = 0, b = 0, w = 0
            for (var i = 0; i < d.length; i += 4) {
                var s = Math.max(d[i], d[i + 1], d[i + 2]) - Math.min(d[i], d[i + 1], d[i + 2]) + 1
                r += d[i] * s; g += d[i + 1] * s; b += d[i + 2] * s; w += s
            }
            Settings.accent = P.nearestAccent(r / w, g / w, b / w)
        }
    }
}
