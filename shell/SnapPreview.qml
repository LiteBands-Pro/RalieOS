import Quickshell
import Quickshell.Wayland
import QtQuick
// Drag-snap preview (Windows 11 style). Click-through overlay; zone name comes from aether-snapd.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    visible: Settings.snapAssist && Sys.snapZone !== ""
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-snap"
    readonly property int top: 32 + 8
    readonly property int dockSz: Settings.dockAutohide ? 0 : 80
    readonly property real L: Settings.dock === "left" ? dockSz : 0
    readonly property real R: Settings.dock === "right" ? dockSz : 0
    readonly property real B: Settings.dock === "bottom" ? dockSz : 0
    readonly property real W: width - L - R
    readonly property real H: height - top - B
    readonly property var Z: ({ left: [0, 0, .5, 1], right: [.5, 0, .5, 1], max: [0, 0, 1, 1], q1: [0, 0, .5, .5], q2: [.5, 0, .5, .5], q3: [0, .5, .5, .5], q4: [.5, .5, .5, .5] })
    readonly property var z: Z[Sys.snapZone] || [0, 0, 0, 0]
    Rectangle {
        x: win.L + win.z[0] * win.W + 8; y: win.top + win.z[1] * win.H + 8
        width: win.z[2] * win.W - 16; height: win.z[3] * win.H - 16
        radius: Theme.rLg; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22); border.width: 2; border.color: Theme.accent
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on y { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on width { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on height { Anim { easing.bezierCurve: Motion.spring } }
    }
}
