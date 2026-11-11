import Quickshell
import Quickshell.Wayland
import QtQuick
PanelWindow {
    id: w
    property bool left: true
    property string action: ""
    anchors { top: true; left: w.left; right: !w.left }
    implicitWidth: 4; implicitHeight: 4
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: Settings.hotCorners
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-corner"
    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: t.restart(); onExited: t.stop() }
    Timer { id: t; interval: 200; onTriggered: w.action === "overview" ? Sys.toggle("overview") : Sys.togglePanel(w.action) }
}
