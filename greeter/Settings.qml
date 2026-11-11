pragma Singleton
import Quickshell
// Greeter has no per-user settings: fixed dark Aether look.
Singleton {
    property string theme: "dark"
    property string accent: "blue"
    property string accentHex: "#6FBEE9"
    property bool reduceMotion: false
    property bool sounds: false
}
