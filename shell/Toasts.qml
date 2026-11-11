import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
PanelWindow {
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 360; implicitHeight: col.implicitHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    mask: Region { item: col }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-toast"
    Column {
        id: col; width: 360; spacing: 8
        Repeater {
            model: Sys.toasts
            NotifCard {
                required property var modelData
                n: modelData; toast: true; width: 360
                Timer { running: n.urgency !== NotificationUrgency.Critical; interval: 6000; onTriggered: Sys.hide(n) }
            }
        }
    }
}
