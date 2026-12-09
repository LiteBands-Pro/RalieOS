pragma Singleton
import Quickshell
// One motion language for the whole shell. Reduce motion => every duration is 0.
Singleton {
    readonly property bool on: !Settings.reduceMotion
    readonly property int fast: on ? 150 : 0
    readonly property int normal: on ? 220 : 0
    readonly property int slow: on ? 300 : 0
    readonly property var ease: [0.22, 1, 0.36, 1, 1, 1]
    readonly property var spring: [0.34, 1.4, 0.64, 1, 1, 1]
    readonly property var exit: [0.4, 0, 1, 1, 1, 1]
}
