import Quickshell
import Quickshell.Wayland
import QtQuick
import "palette.js" as P
// Flat wallpapers drawn from shapes: no bitmap memory, recolor with the accent.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "aether-wallpaper"
    color: Theme.bg
    readonly property bool img: Settings.wallpaper.charAt(0) === "/"
    readonly property real u: Math.min(width, height)

    Image { visible: win.img; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
        source: win.img ? "file://" + Settings.wallpaper : ""; sourceSize: Qt.size(win.width, win.height) }
    Item {
        anchors.fill: parent; visible: !win.img
        // horizon: sun behind a flat band
        Rectangle { visible: Settings.wallpaper === "horizon"; width: win.u * 0.55; height: width; radius: width / 2; color: Theme.accent; x: win.width * 0.58; y: win.height * 0.68 - height * 0.7 }
        Rectangle { visible: Settings.wallpaper === "horizon"; width: win.width; height: win.height * 0.32; y: win.height * 0.68; color: Theme.surface }
        // tiles: three rotated rounded squares
        Repeater { model: Settings.wallpaper === "tiles" ? 3 : 0
            Rectangle { required property int index; width: win.u * (0.42 - index * 0.1); height: width; radius: Theme.rLg * 2; rotation: 15 + index * 10
                x: win.width * (0.3 + index * 0.17); y: win.height * (0.2 + index * 0.12); color: index === 0 ? Theme.accent : index === 1 ? Theme.raised : Theme.surface } }
        // orbit: rings and a dot
        Repeater { model: Settings.wallpaper === "orbit" ? 3 : 0
            Rectangle { required property int index; width: win.u * (0.5 + index * 0.25); height: width; radius: width / 2; color: "transparent"
                border.width: 2; border.color: Theme.border; x: win.width * 0.5 - width / 2; y: win.height * 0.5 - height / 2 } }
        Rectangle { visible: Settings.wallpaper === "orbit"; width: win.u * 0.08; height: width; radius: width / 2; color: Theme.accent; x: win.width * 0.5 + win.u * 0.18; y: win.height * 0.5 - win.u * 0.18 }
    }
    // Optional: derive a curated accent from the image (average color -> nearest of the 8 accents).
    Canvas {
        id: cv; width: 16; height: 16; visible: false
        property string src: win.img && Settings.accentFromWallpaper ? "file://" + Settings.wallpaper : ""
        onSrcChanged: if (src) loadImage(src)
        onImageLoaded: requestPaint()
        onPaint: {
            if (!src || !isImageLoaded(src)) return
            var c = getContext("2d"); c.drawImage(src, 0, 0, 16, 16)
            var d = c.getImageData(0, 0, 16, 16).data, r = 0, g = 0, b = 0, w = 0
            for (var i = 0; i < d.length; i += 4) { var s = Math.max(d[i], d[i+1], d[i+2]) - Math.min(d[i], d[i+1], d[i+2]) + 1; r += d[i]*s; g += d[i+1]*s; b += d[i+2]*s; w += s }
            Settings.accent = P.nearestAccent(r / w, g / w, b / w)
        }
    }
}
