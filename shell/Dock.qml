import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
// Dock: pinned + running apps, minimized windows, hover previews, right-click menu, optional auto-hide.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property bool vert: Settings.dock !== "bottom"
    readonly property bool shown: !Settings.dockAutohide || hot.containsMouse || box.hov
    anchors { bottom: Settings.dock === "bottom"; left: Settings.dock === "left"; right: Settings.dock === "right"; top: vert }
    implicitWidth: vert ? 80 : box.width + 16
    implicitHeight: vert ? box.height + 16 : 80
    exclusionMode: Settings.dockAutohide ? ExclusionMode.Ignore : ExclusionMode.Auto
    color: "transparent"
    mask: Region { item: win.shown ? box : strip }
    WlrLayershell.namespace: "aether-dock"
    Component.onCompleted: Hyprland.refreshToplevels()

    readonly property var pins: Settings.pinned.split(",").filter(x => x)
    function cls(t) { return t.lastIpcObject && t.lastIpcObject.class ? t.lastIpcObject.class.toLowerCase() : "" }
    function isMin(t) { return t.lastIpcObject && t.lastIpcObject.workspace && t.lastIpcObject.workspace.name === "special:minimized" }
    function winsOf(id) { var tl = Hyprland.toplevels.values, o = []; for (var i = 0; i < tl.length; i++) if (cls(tl[i]) === id.toLowerCase()) o.push(tl[i]); return o }
    function pin(id, on) { var p = pins.filter(x => x !== id); if (on) p.push(id); Settings.pinned = p.join(",") }
    readonly property var items: {
        var tl = Hyprland.toplevels.values, out = [], seen = {}
        for (var i = 0; i < pins.length; i++) { out.push({ id: pins[i], pinned: true, entry: DesktopEntries.heuristicLookup(pins[i]) }); seen[pins[i].toLowerCase()] = true }
        for (var j = 0; j < tl.length; j++) { var k = cls(tl[j]); if (k && !seen[k]) { seen[k] = true; out.push({ id: k, pinned: false, entry: DesktopEntries.heuristicLookup(tl[j].lastIpcObject.class) }) } }
        return out
    }
    Connections { target: Hyprland; function onRawEvent(e) { if (["openwindow", "closewindow", "movewindowv2", "activewindowv2"].indexOf(e.name) >= 0) Hyprland.refreshToplevels() } }

    Item { id: strip; x: win.vert ? (Settings.dock === "left" ? 0 : win.width - 4) : 0; y: win.vert ? 0 : win.height - 4; width: win.vert ? 4 : win.width; height: win.vert ? win.height : 4 }
    MouseArea { id: hot; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton; enabled: Settings.dockAutohide }

    Rectangle {
        id: box
        property bool hov: false
        readonly property real off: win.shown ? 0 : 88
        x: (win.width - width) / 2 + (win.vert ? (Settings.dock === "left" ? -off : off) : 0)
        y: (win.height - height) / 2 + (win.vert ? 0 : off)
        Behavior on x { Anim {} }
        Behavior on y { Anim {} }
        width: grid.width + 16; height: grid.height + 16
        radius: Theme.rLg; color: Theme.surface; border.width: 1; border.color: Theme.border
        HoverHandler { onHoveredChanged: box.hov = hovered }
        Grid {
            id: grid
            anchors.centerIn: parent
            columns: win.vert ? 1 : 24; spacing: 8
            Repeater {
                model: win.items
                Item {
                    id: cell
                    required property var modelData
                    width: 48; height: 48
                    readonly property var wins: win.winsOf(modelData.id)
                    readonly property bool anyMin: { for (var i = 0; i < wins.length; i++) if (win.isMin(wins[i])) return true; return false }
                    readonly property bool active: { for (var i = 0; i < wins.length; i++) if (wins[i].activated) return true; return false }
                    function click() {
                        if (!wins.length) { if (modelData.entry) modelData.entry.execute(); return }
                        var t = wins[0]
                        if (anyMin) Quickshell.execDetached(["aether-minimize", "restore", "0x" + t.address])
                        else if (active) Quickshell.execDetached(["aether-minimize", "min", "0x" + t.address])
                        else Hyprland.dispatch("focuswindow address:0x" + t.address)
                    }
                    Image {
                        anchors.centerIn: parent; width: 40; height: 40; sourceSize: Qt.size(48, 48); opacity: cell.anyMin ? 0.5 : 1
                        source: Quickshell.iconPath(cell.modelData.entry ? cell.modelData.entry.icon : cell.modelData.id, "application-x-executable")
                        scale: ma.containsMouse ? 1.2 : 1
                        Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
                    }
                    Rectangle { visible: cell.wins.length > 0; width: cell.active ? 16 : 4; height: 4; radius: 2; color: cell.active ? Theme.accent : Theme.dim
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        Behavior on width { Anim {} } }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onContainsMouseChanged: { if (containsMouse) pv.restart(); else { pv.stop(); preview.visible = false } }
                        onClicked: m => { preview.visible = false; if (m.button === Qt.RightButton) menu.visible = true; else cell.click() }
                    }
                    Timer { id: pv; interval: 450; onTriggered: preview.visible = cell.wins.length > 0 && !menu.visible }

                    // hover preview: live-less thumbnails, captured once when shown
                    PopupWindow {
                        id: preview
                        anchor.item: cell
                        anchor.edges: win.vert ? (Settings.dock === "left" ? Edges.Right : Edges.Left) : Edges.Top
                        anchor.gravity: win.vert ? (Settings.dock === "left" ? Edges.Right : Edges.Left) : Edges.Top
                        implicitWidth: pr.width + 16; implicitHeight: pr.height + 16; color: "transparent"
                        Rectangle { anchors.fill: parent; radius: Theme.rMd; color: Theme.surface; border.width: 1; border.color: Theme.border
                            Row { id: pr; anchors.centerIn: parent; spacing: 8
                                Repeater { model: cell.wins.slice(0, 4)
                                    Column { required property var modelData; spacing: 4
                                        Item { width: 160; height: 100
                                            ScreencopyView { anchors.fill: parent; captureSource: modelData.wayland; live: false; Component.onCompleted: captureFrame() }
                                            Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Theme.border } }
                                        Txt { width: 160; text: modelData.title; font.pixelSize: 12; color: Theme.dim } } } } }
                    }
                    // context menu: windows + actions
                    PopupWindow {
                        id: menu
                        anchor.item: cell
                        anchor.edges: win.vert ? (Settings.dock === "left" ? Edges.Right : Edges.Left) : Edges.Top
                        anchor.gravity: win.vert ? (Settings.dock === "left" ? Edges.Right : Edges.Left) : Edges.Top
                        implicitWidth: 240; implicitHeight: mc.implicitHeight + 16; color: "transparent"
                        HyprlandFocusGrab { windows: [menu]; active: menu.visible; onCleared: menu.visible = false }
                        Rectangle { anchors.fill: parent; radius: Theme.rMd; color: Theme.surface; border.width: 1; border.color: Theme.border
                            Column { id: mc; x: 8; y: 8; width: 224; spacing: 4
                                Repeater { model: cell.wins
                                    Btn { required property var modelData; width: 224; height: 32; flat: true; text: modelData.title; icon: win.isMin(modelData) ? "history" : "layout"
                                        onClicked: { menu.visible = false; win.isMin(modelData) ? Quickshell.execDetached(["aether-minimize", "restore", "0x" + modelData.address]) : Hyprland.dispatch("focuswindow address:0x" + modelData.address) } } }
                                Btn { width: 224; height: 32; flat: true; text: "New window"; icon: "grid"; onClicked: { menu.visible = false; if (cell.modelData.entry) cell.modelData.entry.execute() } }
                                Btn { width: 224; height: 32; flat: true; text: cell.modelData.pinned ? "Unpin from dock" : "Pin to dock"; icon: "check"; onClicked: { menu.visible = false; win.pin(cell.modelData.id, !cell.modelData.pinned) } }
                                Btn { visible: cell.wins.length > 0; width: 224; height: 32; flat: true; text: "Close all"; icon: "x"
                                    onClicked: { menu.visible = false; for (var i = 0; i < cell.wins.length; i++) Hyprland.dispatch("closewindow address:0x" + cell.wins[i].address) } } } }
                    }
                }
            }
        }
    }
}
