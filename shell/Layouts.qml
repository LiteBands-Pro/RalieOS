import Quickshell
import Quickshell.Wayland
import QtQuick
// "Aether Layouts": optional snap picker. Click a zone to snap the active window.
PanelWindow {
    id: win
    screen: Sys.screen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-layouts"
    property bool shown: false
    Component.onCompleted: shown = true
    readonly property var presets: [
        { n: "Halves", z: [{ c: "left", x: 0, y: 0, w: .5, h: 1 }, { c: "right", x: .5, y: 0, w: .5, h: 1 }] },
        { n: "Thirds", z: [{ c: "third1", x: 0, y: 0, w: 1/3, h: 1 }, { c: "third2", x: 1/3, y: 0, w: 1/3, h: 1 }, { c: "third3", x: 2/3, y: 0, w: 1/3, h: 1 }] },
        { n: "Grid", z: [{ c: "q1", x: 0, y: 0, w: .5, h: .5 }, { c: "q2", x: .5, y: 0, w: .5, h: .5 }, { c: "q3", x: 0, y: .5, w: .5, h: .5 }, { c: "q4", x: .5, y: .5, w: .5, h: .5 }] },
        { n: "Focus", z: [{ c: "focus", x: .15, y: .1, w: .7, h: .8 }] },
        { n: "Maximize", z: [{ c: "max", x: 0, y: 0, w: 1, h: 1 }] }
    ]
    Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: win.shown ? 1 : 0; Behavior on opacity { Anim {} } }
    MouseArea { anchors.fill: parent; onClicked: Sys.layouts = false }
    Elev { anchors.fill: lcard; radius: lcard.radius; level: 3 }
    Rectangle {
        id: lcard
        anchors.centerIn: parent; width: row.width + 64; height: row.height + 64
        radius: Theme.rXl; color: Theme.surface; border.width: 1; border.color: Theme.border
        opacity: win.shown ? 1 : 0; scale: win.shown ? 1 : 0.96
        Behavior on opacity { Anim {} }
        Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
        Row {
            id: row; anchors.centerIn: parent; spacing: 24
            Repeater {
                model: win.presets
                Column {
                    required property var modelData
                    spacing: 8
                    Rectangle {
                        width: 128; height: 80; radius: 8; color: "transparent"; border.width: 1; border.color: Theme.border
                        Repeater {
                            model: modelData.z
                            Rectangle {
                                required property var modelData
                                x: 4 + modelData.x * 120; y: 4 + modelData.y * 72; width: modelData.w * 120 - 4; height: modelData.h * 72 - 4
                                radius: 4; color: za.containsMouse ? Theme.accent : Theme.overlay
                                Behavior on color { ColorAnimation { duration: Motion.fast } }
                                MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; onClicked: { Sys.layouts = false; Sys.run(["aether-snap", String(modelData.c)]) } }
                            }
                        }
                    }
                    Txt { text: modelData.n; variant: "caption"; color: Theme.dim; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
        }
    }
}
