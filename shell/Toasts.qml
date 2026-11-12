import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
PanelWindow {
    anchors {
        top: true
        right: true
    }
    margins {
        top: 4
        right: 8
    }
    implicitWidth: 408
    implicitHeight: col.implicitHeight + 40
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    mask: Region { item: col }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aether-toast"
    Column {
        id: col
        x: 12
        y: 8
        width: 384
        spacing: 10
        Repeater {
            model: Sys.toasts
            Item {
                required property var modelData
                width: 384
                height: card.height
                Elev { anchors.fill: card; radius: card.radius; level: 2 }
                NotifCard {
                    id: card
                    n: modelData
                    toast: true
                    width: 384
                    Timer { running: card.n && card.n.urgency !== NotificationUrgency.Critical; interval: 6000; onTriggered: Sys.hide(card.n) }
                }
            }
        }
    }
}
