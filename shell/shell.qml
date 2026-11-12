import Quickshell
import Quickshell.Io
import QtQuick
// Aether Shell entry point: one process, every heavy surface lazy-loaded.
ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Dock {} }
    Variants { model: Quickshell.screens; SnapPreview {} }
    Variants { model: Quickshell.screens; delegate: Scope { required property var modelData
        HotCorner { screen: modelData; left: true; action: "overview" }
        HotCorner { screen: modelData; left: false; action: "notifs" } } }
    LazyLoader { active: Settings.widgets; Variants { model: Quickshell.screens; Widgets {} } }
    LazyLoader { active: Sys.toasts.length > 0; Toasts {} }
    LazyLoader { active: Sys.launcher; Launcher {} }
    LazyLoader { active: Sys.panel !== ""; Panel {} }
    LazyLoader { active: Sys.overview; Overview {} }
    LazyLoader { active: Sys.layouts; Layouts {} }
    LazyLoader { active: Sys.switcher; Switcher {} }
    LazyLoader { active: Sys.settings; SettingsApp {} }
    LazyLoader { active: Settings.loaded && !Settings.firstRunDone; Welcome {} }
    Lock {}

    // Apply GTK/Qt/Hyprland theme files when mode/accent change, and once at startup (settings loaded).
    // One debounced trigger: loading settings changes the key AND flips `loaded`, which used to run aether-theme twice.
    QtObject {
        id: themeApply
        readonly property string key: (Theme.dark ? "dark " : "light ") + (Settings.accent === "custom" ? Settings.accentHex : Settings.accent)
        readonly property bool ready: Settings.loaded
        onKeyChanged: debounce.restart()
        onReadyChanged: debounce.restart()
        readonly property Timer debounce: Timer {
            interval: 150
            onTriggered: if (Settings.loaded) Quickshell.execDetached(["aether-theme"].concat(themeApply.key.split(" ")))
        }
    }

    IpcHandler { target: "ui"
        function launcher(): void { Sys.toggle("launcher") }
        function overview(): void { Sys.toggle("overview") }
        function layouts(): void { Sys.toggle("layouts") }
        function quick(): void { Sys.togglePanel("quick") }
        function notifs(): void { Sys.togglePanel("notifs") }
        function net(): void { Sys.togglePanel("net") }
        function settings(): void { Sys.settings = true }
        function next(): void { Sys.switchStep(1) }
        function prev(): void { Sys.switchStep(-1) }
        function lock(): void { Sys.locked = true }       // unconditional: lock_cmd / before_sleep / Super+L
    }
    IpcHandler { target: "session"
        function idle(): void { if (Settings.autoLock) Sys.locked = true }
    }
    IpcHandler { target: "focus"; function set(mode: string): void { Sys.setFocus(mode) } }
}
