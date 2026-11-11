import Quickshell
import Quickshell.Io
import QtQuick
import "palette.js" as P
// Aether Settings: Appearance, Windows, Alerts & privacy, Modules, Hardware.
FloatingWindow {
    id: win
    title: "Aether Settings"
    visible: true
    color: Theme.bg
    implicitWidth: 760; implicitHeight: 560
    minimumSize: Qt.size(760, 560); maximumSize: Qt.size(760, 560)
    onVisibleChanged: if (!visible) Sys.settings = false
    property string tab: "appearance"
    property bool nvidia: false
    function run(c) { Quickshell.execDetached(["sh", "-c", c]) }
    Process { running: true; command: ["sh", "-c", "lspci 2>/dev/null | grep -qi nvidia && echo 1 || echo 0"]; stdout: StdioCollector { onStreamFinished: win.nvidia = text.trim() === "1" } }

    Column {
        x: 16; y: 16; width: 176; spacing: 8
        Repeater {
            model: [{ v: "appearance", t: "Appearance", i: "sun" }, { v: "windows", t: "Windows", i: "layout" }, { v: "alerts", t: "Alerts & privacy", i: "bell" }, { v: "modules", t: "Modules", i: "grid" }, { v: "hardware", t: "Hardware", i: "sliders" }]
            Btn { required property var modelData; width: 176; flat: true; text: modelData.t; icon: modelData.i; active: win.tab === modelData.v; onClicked: win.tab = modelData.v }
        }
    }
    Flickable {
        x: 208; y: 16; width: parent.width - 224; height: parent.height - 32
        contentHeight: Math.max(ap.implicitHeight, wd.implicitHeight, al.implicitHeight, md.implicitHeight, hw.implicitHeight); clip: true

        Column { id: ap; visible: win.tab === "appearance"; width: parent.width; spacing: 16
            Txt { text: "Theme" }
            Seg { options: [{ v: "auto", t: "Auto" }, { v: "dark", t: "Dark" }, { v: "light", t: "Light" }]; value: Settings.theme; onPick: v => Settings.theme = v }
            Txt { text: "Accent" }
            Flow { width: parent.width; spacing: 8
                Repeater { model: Object.keys(P.accents)
                    Rectangle { required property string modelData; width: 40; height: 40; radius: 20; color: P.accents[modelData].hex; border.width: Settings.accent === modelData ? 3 : 0; border.color: Theme.text
                        MouseArea { anchors.fill: parent; onClicked: { Settings.accentFromWallpaper = false; Settings.accent = modelData } } } } }
            Row { visible: Settings.themer; spacing: 8
                Rectangle { width: 140; height: 40; radius: Theme.rMd; color: Theme.raised
                    TextInput { id: hexIn; anchors.fill: parent; anchors.margins: 12; color: Theme.text; font.family: Theme.font; text: Settings.accentHex; maximumLength: 7 } }
                Btn { text: "Custom accent"; onClicked: { if (/^#[0-9A-Fa-f]{6}$/.test(hexIn.text)) { Settings.accentHex = hexIn.text; Settings.accent = "custom" } } } }
            Btn { text: "Accent from wallpaper image"; active: Settings.accentFromWallpaper; onClicked: Settings.accentFromWallpaper = !Settings.accentFromWallpaper }
            Txt { text: "Wallpaper" }
            Seg { options: [{ v: "horizon", t: "Horizon" }, { v: "tiles", t: "Tiles" }, { v: "orbit", t: "Orbit" }, { v: "plain", t: "Plain" }]; value: Settings.wallpaper; onPick: v => Settings.wallpaper = v }
            Row { spacing: 8
                Rectangle { width: 320; height: 40; radius: Theme.rMd; color: Theme.raised
                    TextInput { id: wpIn; anchors.fill: parent; anchors.margins: 12; color: Theme.text; font.family: Theme.font; clip: true
                        Txt { visible: !wpIn.text; text: "/path/to/image.png"; color: Theme.dim } } }
                Btn { text: "Use image"; onClicked: if (wpIn.text.charAt(0) === "/") Settings.wallpaper = wpIn.text } }
            Txt { text: "Dock" }
            Seg { options: [{ v: "bottom", t: "Bottom" }, { v: "left", t: "Left" }, { v: "right", t: "Right" }]; value: Settings.dock; onPick: v => Settings.dock = v }
            Flow { width: parent.width; spacing: 8
                Btn { text: "Auto-hide dock"; active: Settings.dockAutohide; onClicked: Settings.dockAutohide = !Settings.dockAutohide }
                Btn { text: "Reduce motion"; active: Settings.reduceMotion; onClicked: Settings.reduceMotion = !Settings.reduceMotion }
                Btn { text: "Blur (uses RAM)"; active: Settings.blur; onClicked: Settings.blur = !Settings.blur }
                Btn { text: "Sounds"; active: Settings.sounds; onClicked: Settings.sounds = !Settings.sounds }
                Btn { text: "Hot corners"; active: Settings.hotCorners; onClicked: Settings.hotCorners = !Settings.hotCorners } }
        }

        Column { id: wd; visible: win.tab === "windows"; width: parent.width; spacing: 16
            Txt { text: "Window mode" }
            Seg { options: [{ v: "floating", t: "Floating (default)" }, { v: "tiling", t: "Tiling" }]; value: Settings.tiling ? "tiling" : "floating"; onPick: v => Settings.tiling = v === "tiling" }
            Txt { text: "Snap assist: drag a window to an edge or corner to snap it"; color: Theme.dim }
            Btn { text: "Snap assist"; active: Settings.snapAssist; onClicked: Settings.snapAssist = !Settings.snapAssist }
            Txt { text: "Title bar buttons" }
            Seg { options: [{ v: "right", t: "Right (Windows)" }, { v: "left", t: "Left (macOS)" }]; value: Settings.titleButtons; onPick: v => Settings.titleButtons = v }
            Txt { text: "Focus" }
            Seg { options: [{ v: "click", t: "Click to focus" }, { v: "follow", t: "Focus follows mouse" }]; value: Settings.focusMode; onPick: v => Settings.focusMode = v }
            Btn { text: "Open Aether Layouts"; icon: "layout"; onClicked: { Sys.settings = false; Sys.layouts = true } }
        }

        Column { id: al; visible: win.tab === "alerts"; width: parent.width; spacing: 16
            Btn { text: "Privacy indicators (mic, camera, screen)"; active: Settings.privacyIndicators; onClicked: Settings.privacyIndicators = !Settings.privacyIndicators }
            Btn { text: "Lock screen after 5 min idle"; active: Settings.autoLock; onClicked: Settings.autoLock = !Settings.autoLock }
            Btn { text: "Do Not Disturb"; active: Settings.dnd; onClicked: Settings.dnd = !Settings.dnd }
            Btn { text: "DND schedule"; active: Settings.dndSchedule; onClicked: Settings.dndSchedule = !Settings.dndSchedule }
            Row { spacing: 8; visible: Settings.dndSchedule
                Txt { text: "From"; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 80; height: 40; radius: Theme.rMd; color: Theme.raised; TextInput { id: fIn; anchors.fill: parent; anchors.margins: 12; color: Theme.text; font.family: Theme.font; text: Settings.dndFrom; onEditingFinished: if (/^\d\d:\d\d$/.test(text)) Settings.dndFrom = text } }
                Txt { text: "to"; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 80; height: 40; radius: Theme.rMd; color: Theme.raised; TextInput { id: tIn; anchors.fill: parent; anchors.margins: 12; color: Theme.text; font.family: Theme.font; text: Settings.dndTo; onEditingFinished: if (/^\d\d:\d\d$/.test(text)) Settings.dndTo = text } } }
            Txt { text: "Location: no location service is installed, so there is nothing to indicate."; color: Theme.dim; width: parent.width; wrapMode: Text.Wrap }
        }

        Column { id: md; visible: win.tab === "modules"; width: parent.width; spacing: 12
            Repeater {
                model: [{ id: "clipboard", t: "Clipboard history", d: "cliphist; browse with # in the launcher" },
                        { id: "recorder", t: "Screen recorder", d: "wf-recorder; Super+Shift+R toggles" },
                        { id: "store", t: "App store (Flatpak)", d: "Bazaar from Flathub" },
                        { id: "themer", t: "Theme customizer", d: "custom accent colors (needs python)" }]
                Rectangle { required property var modelData; width: parent.width; height: 64; radius: Theme.rMd; color: Theme.surface
                    Column { x: 16; anchors.verticalCenter: parent.verticalCenter; Txt { text: modelData.t } Txt { text: modelData.d; color: Theme.dim; font.pixelSize: 12 } }
                    Row { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }; spacing: 8
                        Btn { height: 32; text: "Install"; onClicked: { win.run("foot -e pkexec aether-module install " + modelData.id); if (modelData.id === "themer") Settings.themer = true } }
                        Btn { height: 32; text: "Remove"; onClicked: { win.run("foot -e pkexec aether-module remove " + modelData.id); if (modelData.id === "themer") Settings.themer = false } } } }
            }
            Btn { text: "Desktop widgets (clock)"; active: Settings.widgets; onClicked: Settings.widgets = !Settings.widgets }
        }

        Column { id: hw; visible: win.tab === "hardware"; width: parent.width; spacing: 12
            Btn { visible: win.nvidia; text: "Install NVIDIA driver (one click)"; icon: "check"; onClicked: win.run("foot -e aether-nvidia") }
            Btn { text: "Network connections"; icon: "wifi"; onClicked: win.run("nm-connection-editor") }
            Btn { text: "Displays & scaling"; icon: "screen"; onClicked: win.run("nwg-displays") }
            Btn { text: "Sound devices"; icon: "volume"; onClicked: win.run("pavucontrol") }
            Btn { text: "Printers"; icon: "grid"; onClicked: win.run("system-config-printer") }
            Btn { text: "Fingerprint enrollment"; icon: "lock"; onClicked: win.run("foot -e fprintd-enroll") }
            Btn { text: "Firmware updates"; icon: "history"; onClicked: win.run("foot -e sh -c 'fwupdmgr refresh; fwupdmgr update; read -p Done'") }
            Btn { text: "System update (with snapshot)"; icon: "power"; onClicked: win.run("foot -e aether-update") }
        }
    }
}
