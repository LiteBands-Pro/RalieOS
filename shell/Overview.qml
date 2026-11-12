import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
// Task view: workspaces with window thumbnails. Drag a thumbnail onto another workspace to move it.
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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aether-overview"
    property bool shown: false
    readonly property var wsList: {
        var m = 1, ws = Hyprland.workspaces.values
        for (var i = 0; i < ws.length; i++) if (ws[i].id > m) m = ws[i].id
        var o = []
        for (var j = 1; j <= Math.min(m + 1, 6); j++) o.push(j)
        return o
    }
    function winsOn(id) {
        var tl = Hyprland.toplevels.values, o = []
        for (var i = 0; i < tl.length; i++) { var w = tl[i].lastIpcObject.workspace; if (w && w.id === id) o.push(tl[i]) }
        return o
    }
    readonly property var minimized: {
        var tl = Hyprland.toplevels.values, o = []
        for (var i = 0; i < tl.length; i++) { var w = tl[i].lastIpcObject.workspace; if (w && w.name === "special:minimized") o.push(tl[i]) }
        return o
    }
    Component.onCompleted: { Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels(); shown = true; root.forceActiveFocus() }
    Rectangle {
        id: root
        anchors.fill: parent
        color: Theme.scrim
        opacity: win.shown ? 1 : 0
        focus: true
        Behavior on opacity { Anim {} }
        Keys.onEscapePressed: Sys.overview = false
        MouseArea { anchors.fill: parent; onClicked: Sys.overview = false }
        Flow {
            anchors.centerIn: parent
            width: Math.min(parent.width - 96, 3 * 392)
            spacing: 24
            Repeater {
                model: win.wsList
                Item {
                    id: slot
                    required property int modelData
                    width: 368
                    height: 256
                    Elev { anchors.fill: card; radius: card.radius; level: 2 }
                    Rectangle {
                        id: card
                        anchors.fill: parent
                        radius: Theme.rXl
                        color: Theme.surface
                        readonly property bool cur: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === slot.modelData
                        border.width: cur ? 2 : 1
                        border.color: cur ? Theme.accent : Theme.border
                        scale: win.shown ? 1 : 0.96
                        Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
                        TapHandler { onTapped: { Hyprland.dispatch("workspace " + slot.modelData); Sys.overview = false } }
                        DropArea {
                            anchors.fill: parent
                            keys: ["win"]
                            onDropped: d => { Hyprland.dispatch("movetoworkspacesilent " + slot.modelData + ",address:0x" + d.source.t.address); Hyprland.refreshToplevels() }
                        }
                        Txt { x: 20; y: 16; variant: "label"; text: "Workspace " + slot.modelData; color: card.cur ? Theme.accentText : Theme.dim }
                        Flow {
                            x: 16
                            y: 48
                            width: parent.width - 32
                            spacing: 8
                            Repeater {
                                model: win.winsOn(slot.modelData)
                                Item {
                                    id: cell
                                    required property var modelData
                                    property var t: modelData
                                    width: 160
                                    height: 100
                                    z: ma.drag.active ? 100 : 0
                                    Item {
                                        id: th
                                        width: 160
                                        height: 100
                                        Drag.active: ma.drag.active
                                        Drag.keys: ["win"]
                                        Drag.source: cell
                                        Drag.hotSpot.x: 80
                                        Drag.hotSpot.y: 50
                                        Rectangle { anchors.fill: parent; radius: Theme.rSm; color: Theme.bg }
                                        ScreencopyView { anchors.fill: parent; captureSource: cell.modelData.wayland; live: false; Component.onCompleted: captureFrame() }
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Theme.rSm
                                            color: "transparent"
                                            border.width: cell.modelData.activated ? 2 : 1
                                            border.color: cell.modelData.activated ? Theme.accent : Theme.border
                                        }
                                        MouseArea {
                                            id: ma
                                            anchors.fill: parent
                                            drag.target: th
                                            onClicked: { Hyprland.dispatch("focuswindow address:0x" + cell.modelData.address); Sys.overview = false }
                                            onReleased: { th.Drag.drop(); th.x = 0; th.y = 0 }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        Row {
            visible: win.minimized.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 120
            spacing: 8
            Txt { text: "Minimized"; color: Theme.onPhotoDim; anchors.verticalCenter: parent.verticalCenter }
            Repeater {
                model: win.minimized
                Btn { required property var modelData; text: modelData.title; icon: "history"; onClicked: { Quickshell.execDetached(["aether-minimize", "restore", "0x" + modelData.address]); Sys.overview = false } }
            }
        }
    }
}
