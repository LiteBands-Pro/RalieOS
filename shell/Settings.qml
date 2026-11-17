pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
// Persistent user settings (~/.config/aether/settings.json), shared with the Welcome flow.
Singleton {
    id: r
    property bool loaded: false
    property alias theme: a.theme
    property alias accent: a.accent
    property alias accentHex: a.accentHex
    property alias accentFromWallpaper: a.accentFromWallpaper
    property alias dock: a.dock
    property alias wallpaper: a.wallpaper
    property alias wallpaperDim: a.wallpaperDim
    property alias reduceMotion: a.reduceMotion
    property alias blur: a.blur
    property alias sounds: a.sounds
    property alias hotCorners: a.hotCorners
    property alias privacyIndicators: a.privacyIndicators
    property alias autoLock: a.autoLock
    property alias dnd: a.dnd
    property alias dndSchedule: a.dndSchedule
    property alias dndFrom: a.dndFrom
    property alias dndTo: a.dndTo
    property alias focus: a.focus
    property alias widgets: a.widgets
    property alias themer: a.themer
    property alias firstRunDone: a.firstRunDone
    // photo used by lock screen / greeter even when the wallpaper is set to a flat color
    readonly property string photo: a.wallpaper.charAt(0) === "/" ? a.wallpaper : "/usr/share/backgrounds/aether/default.jpg"
    property alias pinned: a.pinned
    property alias dockAutohide: a.dockAutohide
    property alias tiling: a.tiling
    property alias snapAssist: a.snapAssist
    property alias titleButtons: a.titleButtons
    property alias focusMode: a.focusMode
    FileView {
        path: Quickshell.env("HOME") + "/.config/aether/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: r.loaded = true
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) { writeAdapter(); r.loaded = true } }
        adapter: JsonAdapter {
            id: a
            property string theme: "dark"
            property string accent: "blue"
            property string accentHex: "#4C8DFF"
            property bool accentFromWallpaper: false
            property string dock: "bottom"
            property string wallpaper: "/usr/share/backgrounds/aether/default.jpg"
            property bool wallpaperDim: true
            property bool reduceMotion: false
            property bool blur: false
            property bool sounds: true
            property bool hotCorners: true
            property bool privacyIndicators: true
            property bool autoLock: true
            property bool dnd: false
            property bool dndSchedule: false
            property string dndFrom: "22:00"
            property string dndTo: "07:00"
            property string focus: "off"
            property bool widgets: false
            property bool themer: false
            property bool firstRunDone: false
            property string pinned: "brave-browser,foot,thunar,mousepad,mpv,aether-settings"
            property bool dockAutohide: false
            property bool tiling: false
            property bool snapAssist: true
            property string titleButtons: "right"
            property string focusMode: "click"
        }
    }
}
