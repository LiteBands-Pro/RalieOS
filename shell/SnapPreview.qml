import Quickshell
import Quickshell.Wayland
import QtQuick
// Drag-snap preview (Windows 11 style). Click-through overlay; the zone name comes from aether-snapd.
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
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Settings.snapAssist && Sys.snapZone !== ""
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-snap"
    // usable area = screen minus bar (top) and dock (one side, unless auto-hide)
    readonly property int insetTop: Theme.barH
    readonly property int insetDock: Settings.dockAutohide ? 0 : Theme.dockZone
    readonly property real insetLeft: Settings.dock === "left" ? insetDock : 0
    readonly property real insetRight: Settings.dock === "right" ? insetDock : 0
    readonly property real insetBottom: Settings.dock === "bottom" ? insetDock : 0
    readonly property real areaW: width - insetLeft - insetRight
    readonly property real areaH: height - insetTop - insetBottom
    // [x, y, w, h] as fractions of the usable area
    readonly property var zones: ({
        left: [0, 0, 0.5, 1], right: [0.5, 0, 0.5, 1], max: [0, 0, 1, 1],
        q1: [0, 0, 0.5, 0.5], q2: [0.5, 0, 0.5, 0.5], q3: [0, 0.5, 0.5, 0.5], q4: [0.5, 0.5, 0.5, 0.5] })
    readonly property var zone: zones[Sys.snapZone] || [0, 0, 0, 0]
    Rectangle {
        x: win.insetLeft + win.zone[0] * win.areaW + 8
        y: win.insetTop + win.zone[1] * win.areaH + 8
        width: win.zone[2] * win.areaW - 16
        height: win.zone[3] * win.areaH - 16
        radius: Theme.rLg
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20)
        border.width: 2
        border.color: Theme.accent
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on y { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on width { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on height { Anim { easing.bezierCurve: Motion.spring } }
    }
}
