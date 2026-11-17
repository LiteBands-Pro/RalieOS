import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import "palette.js" as P
// Aether Settings: Appearance (with a photo wallpaper picker), Windows, Alerts & privacy, Modules, Hardware.
FloatingWindow {
    id: win
    title: "Aether Settings"
    visible: true
    color: Theme.bg
    // fits any logical screen size (1280x800, 1920x1080, or 4K at scale 2): never larger than the free area
    readonly property int freeW: Sys.screen ? Sys.screen.width - 64 : 1280
    readonly property int freeH: Sys.screen ? Sys.screen.height - Theme.barH - Theme.dockZone - 24 : 700
    implicitWidth: Math.max(720, Math.min(920, freeW))
    implicitHeight: Math.max(480, Math.min(640, freeH))
    minimumSize: Qt.size(implicitWidth, implicitHeight)
    maximumSize: Qt.size(implicitWidth, implicitHeight)
    onVisibleChanged: if (!visible) Sys.settings = false
    // window outline: 1px hairline so the light-theme window edge is defined against the desktop
    Rectangle { anchors.fill: parent; z: 100; color: "transparent"; border.width: 1; border.color: Theme.border }
    property string tab: "appearance"
    property bool nvidia: false
    function run(argv) { Quickshell.execDetached(argv) }
    // terminal command that stays open on failure so the user can read the error
    function term(argv) { Quickshell.execDetached(["foot", "-e", "sh", "-c", '"$@" || { rc=$?; echo; echo "Failed (exit $rc). Press Enter to close."; read -r _; }', "sh"].concat(argv)) }
    Process { running: true; command: ["sh", "-c", "lspci 2>/dev/null | grep -qi nvidia && echo 1 || echo 0"]; stdout: StdioCollector { onStreamFinished: win.nvidia = text.trim() === "1" } }

    // ---- sidebar
    Rectangle {
        id: side
        width: 232
        height: parent.height
        color: Theme.surface
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border }
        Row {
            x: 20
            y: 24
            spacing: 10
            Image { width: 28; height: 28; sourceSize: Qt.size(64, 64); source: "file:///usr/share/aether/brand/aether-mark-64.png" }
            Txt { variant: "title"; text: "Settings"; anchors.verticalCenter: parent.verticalCenter }
        }
        Column {
            x: 12
            y: 80
            width: parent.width - 24
            spacing: 4
            Repeater {
                model: [{ v: "appearance", t: "Appearance", i: "sun" }, { v: "windows", t: "Windows", i: "layout" }, { v: "alerts", t: "Alerts & privacy", i: "bell" }, { v: "modules", t: "Modules", i: "grid" }, { v: "hardware", t: "Hardware", i: "sliders" }]
                Rectangle {
                    required property var modelData
                    width: parent.width
                    height: 42
                    radius: Theme.rMd
                    color: win.tab === modelData.v ? Theme.overlay : nav.hovered ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Motion.fast } }
                    Rectangle { visible: win.tab === modelData.v; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 18; radius: 2; color: Theme.accent }
                    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: modelData.i; size: 18; color: win.tab === modelData.v ? Theme.accentText : Theme.dim }
                    Txt { x: 46; anchors.verticalCenter: parent.verticalCenter; variant: "label"; text: modelData.t; color: win.tab === modelData.v ? Theme.text : Theme.dim }
                    HoverHandler { id: nav; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: win.tab = modelData.v }
                }
            }
        }
    }

    // ---- content
    Flickable {
        x: side.width + 28
        y: 0
        width: parent.width - side.width - 56
        height: parent.height
        contentHeight: Math.max(ap.implicitHeight, wd.implicitHeight, al.implicitHeight, md.implicitHeight, hw.implicitHeight) + 56
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // ===== Appearance
        Column {
            id: ap
            visible: win.tab === "appearance"
            y: 28
            width: parent.width
            spacing: 16
            Txt { variant: "display"; text: "Appearance" }
            Card {
                width: parent.width
                SetRow { label: "Theme"; sub: "Auto switches at sunrise and sunset hours"
                    Seg { options: [{ v: "auto", t: "Auto" }, { v: "dark", t: "Dark" }, { v: "light", t: "Light" }]; value: Settings.theme; onPick: v => Settings.theme = v } }
                SetRow { label: "Accent color"
                    Row {
                        spacing: 8
                        Repeater {
                            model: Object.keys(P.accents)
                            Rectangle {
                                required property string modelData
                                width: 26
                                height: 26
                                radius: 13
                                color: P.accents[modelData].hex
                                border.width: Settings.accent === modelData ? 3 : 0
                                border.color: Theme.text
                                scale: sw.hovered ? 1.12 : 1
                                Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
                                HoverHandler { id: sw; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: { Settings.accentFromWallpaper = false; Settings.accent = modelData } }
                            }
                        }
                    }
                }
                SetRow { visible: Settings.themer; label: "Custom accent"; sub: "Theme customizer module"
                    Rectangle {
                        width: 110
                        height: 36
                        radius: Theme.rSm
                        color: Theme.raised
                        border.width: 1
                        border.color: Theme.border
                        TextInput { id: hexIn; anchors.fill: parent; anchors.margins: 10; color: Theme.text; font.family: Theme.font; text: Settings.accentHex; maximumLength: 7 }
                    }
                    Btn { height: 36; text: "Apply"; onClicked: { if (/^#[0-9A-Fa-f]{6}$/.test(hexIn.text)) { Settings.accentHex = hexIn.text; Settings.accent = "custom" } } }
                }
                SetRow { label: "Accent from wallpaper"; sub: "Picks the closest of the 8 accents to the photo"
                    Toggle { checked: Settings.accentFromWallpaper; onToggled: v => Settings.accentFromWallpaper = v } }
                SetRow { label: "Dock position"
                    Seg { options: [{ v: "bottom", t: "Bottom" }, { v: "left", t: "Left" }, { v: "right", t: "Right" }]; value: Settings.dock; onPick: v => Settings.dock = v } }
                SetRow { label: "Auto-hide dock"; sep: false
                    Toggle { checked: Settings.dockAutohide; onToggled: v => Settings.dockAutohide = v } }
            }
            Txt { variant: "heading"; text: "Wallpaper"; topPadding: 8 }
            Card {
                id: wcard
                width: parent.width
                readonly property real tw: (width - 32 - 24) / 3
                Flow {
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: FolderListModel {
                            id: photos
                            folder: "file:///usr/share/backgrounds/aether"
                            nameFilters: ["*.jpg", "*.jpeg", "*.png"]
                            showDirs: false
                            sortField: FolderListModel.Name
                        }
                        Rectangle {
                            required property string fileName
                            required property string filePath
                            visible: fileName !== "default.jpg"
                            width: visible ? wcard.tw : 0
                            height: visible ? wcard.tw * 9 / 16 : 0
                            radius: Theme.rMd
                            color: Theme.bg
                            clip: true
                            readonly property bool sel: Settings.wallpaper === filePath
                            Image { anchors.fill: parent; asynchronous: true; cache: true; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(420, 236); source: "file://" + parent.filePath; scale: th.hovered ? 1.04 : 1
                                Behavior on scale { Anim {} } }
                            Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: parent.sel ? 3 : 1; border.color: parent.sel ? Theme.accent : Theme.border }
                            Rectangle { visible: parent.sel; x: parent.width - 30; y: 8; width: 22; height: 22; radius: 11; color: Theme.accent
                                Icon { anchors.centerIn: parent; name: "check"; size: 14; color: Theme.onAccent } }
                            HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Settings.wallpaper = parent.filePath }
                        }
                    }
                    Rectangle {
                        width: wcard.tw
                        height: wcard.tw * 9 / 16
                        radius: Theme.rMd
                        color: Theme.bg
                        border.width: Settings.wallpaper === "plain" ? 2 : 1
                        border.color: Settings.wallpaper === "plain" ? Theme.accent : Theme.border
                        Txt { anchors.centerIn: parent; variant: "label"; text: "Solid color"; color: Theme.dim }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Settings.wallpaper = "plain" }
                    }
                }
                Txt { visible: photos.count === 0; width: parent.width; variant: "caption"; color: Theme.dim; wrapMode: Text.Wrap; elide: Text.ElideNone
                    text: "No wallpapers installed. See /usr/share/backgrounds/aether (build with tools/fetch-wallpapers.sh)." }
                SetRow { label: "Dim in dark mode"; sub: "Keeps the dock and text readable on bright photos"; sep: false
                    Toggle { checked: Settings.wallpaperDim; onToggled: v => Settings.wallpaperDim = v } }
            }
            Txt { variant: "heading"; text: "Effects"; topPadding: 8 }
            Card {
                width: parent.width
                SetRow { label: "Reduce motion"; sub: "Turns every animation off"
                    Toggle { checked: Settings.reduceMotion; onToggled: v => Settings.reduceMotion = v } }
                SetRow { label: "Window blur"; sub: "Uses extra GPU and RAM"
                    Toggle { checked: Settings.blur; onToggled: v => Settings.blur = v } }
                SetRow { label: "Sounds"
                    Toggle { checked: Settings.sounds; onToggled: v => Settings.sounds = v } }
                SetRow { label: "Hot corners"; sep: false
                    Toggle { checked: Settings.hotCorners; onToggled: v => Settings.hotCorners = v } }
            }
        }

        // ===== Windows
        Column {
            id: wd
            visible: win.tab === "windows"
            y: 28
            width: parent.width
            spacing: 16
            Txt { variant: "display"; text: "Windows" }
            Card {
                width: parent.width
                SetRow { label: "Window mode"; sub: "Floating keeps every window where you put it"
                    Seg { options: [{ v: "floating", t: "Floating" }, { v: "tiling", t: "Tiling" }]; value: Settings.tiling ? "tiling" : "floating"; onPick: v => Settings.tiling = v === "tiling" } }
                SetRow { label: "Snap assist"; sub: "Drag a title bar to an edge or corner to snap"
                    Toggle { checked: Settings.snapAssist; onToggled: v => Settings.snapAssist = v } }
                SetRow { label: "Title bar buttons"
                    Seg { options: [{ v: "right", t: "Right" }, { v: "left", t: "Left" }]; value: Settings.titleButtons; onPick: v => Settings.titleButtons = v } }
                SetRow { label: "Focus"; sep: false
                    Seg { options: [{ v: "click", t: "Click" }, { v: "follow", t: "Follows mouse" }]; value: Settings.focusMode; onPick: v => Settings.focusMode = v } }
            }
            Btn { text: "Open Aether Layouts"; icon: "layout"; onClicked: { Sys.settings = false; Sys.layouts = true } }
        }

        // ===== Alerts & privacy
        Column {
            id: al
            visible: win.tab === "alerts"
            y: 28
            width: parent.width
            spacing: 16
            Txt { variant: "display"; text: "Alerts & privacy" }
            Card {
                width: parent.width
                SetRow { label: "Privacy indicators"; sub: "Shows when apps use the mic, camera or screen"
                    Toggle { checked: Settings.privacyIndicators; onToggled: v => Settings.privacyIndicators = v } }
                SetRow { label: "Lock after 5 minutes idle"
                    Toggle { checked: Settings.autoLock; onToggled: v => Settings.autoLock = v } }
                SetRow { label: "Do Not Disturb"
                    Toggle { checked: Settings.dnd; onToggled: v => Settings.dnd = v } }
                SetRow { label: "Do Not Disturb schedule"; sep: Settings.dndSchedule
                    Toggle { checked: Settings.dndSchedule; onToggled: v => Settings.dndSchedule = v } }
                SetRow { visible: Settings.dndSchedule; label: "Quiet hours"; sub: "From / to, 24-hour"; sep: false
                    Rectangle { width: 72; height: 36; radius: Theme.rSm; color: Theme.raised; border.width: 1; border.color: Theme.border
                        TextInput { anchors.fill: parent; anchors.margins: 10; color: Theme.text; font.family: Theme.font; text: Settings.dndFrom; onEditingFinished: if (/^\d\d:\d\d$/.test(text)) Settings.dndFrom = text } }
                    Txt { text: "to"; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Rectangle { width: 72; height: 36; radius: Theme.rSm; color: Theme.raised; border.width: 1; border.color: Theme.border
                        TextInput { anchors.fill: parent; anchors.margins: 10; color: Theme.text; font.family: Theme.font; text: Settings.dndTo; onEditingFinished: if (/^\d\d:\d\d$/.test(text)) Settings.dndTo = text } }
                }
            }
            Txt { width: parent.width; variant: "caption"; color: Theme.dim; wrapMode: Text.Wrap; elide: Text.ElideNone; text: "Location: no location service is installed, so there is nothing to indicate." }
        }

        // ===== Modules
        Column {
            id: md
            visible: win.tab === "modules"
            y: 28
            width: parent.width
            spacing: 16
            Txt { variant: "display"; text: "Modules" }
            Card {
                width: parent.width
                Repeater {
                    model: [{ id: "clipboard", t: "Clipboard history", d: "Browse with # in the launcher" },
                            { id: "recorder", t: "Screen recorder", d: "Super+Shift+R starts and stops" },
                            { id: "store", t: "App store", d: "Flatpak apps from Flathub" },
                            { id: "themer", t: "Theme customizer", d: "Custom accent colors (installs python)" }]
                    SetRow {
                        required property var modelData
                        label: modelData.t
                        sub: modelData.d
                        Btn { height: 34; text: "Install"; onClicked: { win.term(["pkexec", "/usr/lib/aether/aether-module", "install", String(modelData.id)]); if (modelData.id === "themer") Settings.themer = true } }
                        Btn { height: 34; text: "Remove"; onClicked: { win.term(["pkexec", "/usr/lib/aether/aether-module", "remove", String(modelData.id)]); if (modelData.id === "themer") Settings.themer = false } }
                    }
                }
                SetRow { label: "Desktop widgets"; sub: "Clock on the wallpaper"; sep: false
                    Toggle { checked: Settings.widgets; onToggled: v => Settings.widgets = v } }
            }
        }

        // ===== Hardware
        Column {
            id: hw
            visible: win.tab === "hardware"
            y: 28
            width: parent.width
            spacing: 16
            Txt { variant: "display"; text: "Hardware" }
            Card {
                width: parent.width
                SetRow { visible: win.nvidia; label: "NVIDIA driver"; sub: "Open kernel modules (Turing and newer)"
                    Btn { height: 34; primary: true; text: "Install"; onClicked: win.term(["/usr/lib/aether/aether-nvidia"]) } }
                SetRow { label: "Network connections"; Btn { height: 34; text: "Open"; onClicked: win.run(["nm-connection-editor"]) } }
                SetRow { label: "Displays & scaling"; Btn { height: 34; text: "Open"; onClicked: win.run(["nwg-displays"]) } }
                SetRow { label: "Sound devices"; Btn { height: 34; text: "Open"; onClicked: win.run(["pavucontrol"]) } }
                SetRow { label: "Printers"; Btn { height: 34; text: "Open"; onClicked: win.run(["system-config-printer"]) } }
                SetRow { label: "Fingerprint"; sub: "Enroll a finger for the lock screen"; Btn { height: 34; text: "Enroll"; onClicked: win.term(["fprintd-enroll"]) } }
                SetRow { label: "Firmware updates"; Btn { height: 34; text: "Check"; onClicked: win.term(["sh", "-c", "fwupdmgr refresh; fwupdmgr update"]) } }
                SetRow { label: "System update"; sub: "Takes a snapshot first"; sep: false; Btn { height: 34; text: "Update"; onClicked: win.term(["/usr/lib/aether/aether-update"]) } }
            }
        }
    }
}
