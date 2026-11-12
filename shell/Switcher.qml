import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
// Alt+Tab: MRU window list with thumbnails. Release Alt to activate, Esc to cancel.
PanelWindow {
    id: win
    screen: Sys.screen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aether-switcher"
    property var list: []
    readonly property int idx: list.length ? ((Sys.switchIdx % list.length) + list.length) % list.length : 0
    Component.onCompleted: {
        Hyprland.refreshToplevels()
        var tl = Hyprland.toplevels.values, a = []
        for (var i = 0; i < tl.length; i++) a.push(tl[i])
        a.sort((x, y) => (x.lastIpcObject.focusHistoryID || 0) - (y.lastIpcObject.focusHistoryID || 0))
        list = a; root.forceActiveFocus()
    }
    function commit() {
        var t = list[idx]; Sys.switcher = false
        if (!t) return
        if (t.lastIpcObject.workspace && t.lastIpcObject.workspace.name === "special:minimized") Quickshell.execDetached(["aether-minimize", "restore", "0x" + t.address])
        else Hyprland.dispatch("focuswindow address:0x" + t.address)
    }
    Item {
        id: root; anchors.fill: parent; focus: true
        Keys.onPressed: e => { if (e.key === Qt.Key_Tab) Sys.switchStep(e.modifiers & Qt.ShiftModifier ? -1 : 1); else if (e.key === Qt.Key_Backtab) Sys.switchStep(-1); else if (e.key === Qt.Key_Escape) Sys.switcher = false; else if (e.key === Qt.Key_Return) win.commit() }
        Keys.onReleased: e => { if (e.key === Qt.Key_Alt || e.key === Qt.Key_Meta) win.commit() }
        Rectangle { anchors.fill: parent; color: Theme.scrim }
        Elev { anchors.fill: scard; radius: scard.radius; level: 3 }
        Rectangle {
            id: scard
            anchors.centerIn: parent; width: Math.min(row.width + 48, parent.width - 64); height: row.height + 48
            radius: Theme.rXl; color: Theme.surface; border.width: 1; border.color: Theme.border
            Row {
                id: row; anchors.centerIn: parent; spacing: 16
                Repeater {
                    model: win.list
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 176; height: 144; radius: Theme.rMd; color: index === win.idx ? Theme.raised : "transparent"
                        border.width: index === win.idx ? 2 : 0; border.color: Theme.accent
                        Column { anchors.centerIn: parent; spacing: 8
                            Item { width: 160; height: 100
                                ScreencopyView { anchors.fill: parent; captureSource: modelData.wayland; live: false; Component.onCompleted: captureFrame() } }
                            Txt { width: 160; variant: "caption"; text: modelData.title; horizontalAlignment: Text.AlignHCenter } }
                        MouseArea { anchors.fill: parent; onClicked: { Sys.switchIdx = index; win.commit() } }
                    }
                }
            }
        }
    }
}
