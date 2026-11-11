import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import QtQuick

PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: 32
    color: Theme.bg
    WlrLayershell.namespace: "aether-bar"
    SystemClock { id: clk; precision: SystemClock.Minutes }

    Row {
        spacing: 12
        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Icon { name: "grid"; size: 16; anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Sys.toggle("overview") } }
        Row {
            spacing: 6; anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: Hyprland.workspaces
                Rectangle {
                    required property var modelData
                    visible: modelData.id > 0
                    width: modelData.focused ? 24 : 8; height: 8; radius: 4
                    color: modelData.focused ? Theme.accent : Theme.border
                    Behavior on width { Anim { easing.bezierCurve: Motion.spring } }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Hyprland.dispatch("workspace " + modelData.id) }
                }
            }
        }
        Txt { text: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""; width: Math.min(implicitWidth, 360); color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    }

    Txt {
        anchors.centerIn: parent
        text: Qt.formatDateTime(clk.date, "ddd d MMM   HH:mm")
        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: Sys.togglePanel("notifs") }
    }

    MouseArea { anchors.fill: rightRow; anchors.margins: -8; onClicked: Sys.togglePanel("quick") }
    Row {
        id: rightRow
        spacing: 12
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        Repeater {
            model: Settings.privacyIndicators ? Sys.privacy : []
            Rectangle {
                required property var modelData
                width: 20; height: 20; radius: 10
                color: modelData.kind === "screen" ? Theme.danger : modelData.kind === "camera" ? Theme.ok : Theme.warn
                Icon { anchors.centerIn: parent; size: 12; color: "#0F1115"; name: modelData.kind === "mic" ? "mic" : modelData.kind === "camera" ? "camera" : "screen" }
                MouseArea { anchors.fill: parent; onClicked: modelData.kind === "mic" ? Sys.toggleMic() : modelData.kind === "camera" ? Sys.toggleCam() : Sys.killScreen() }
            }
        }
        Btn { visible: Sys.snapshotBoot; height: 24; icon: "history"; text: "Restore this state"; onClicked: Sys.sh("pkexec /usr/lib/aether/aether-restore") }
        Icon { visible: Sys.dnd; name: "moon"; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        Icon { name: Sys.sink && Sys.sink.audio && Sys.sink.audio.muted ? "volume-mute" : "volume"; anchors.verticalCenter: parent.verticalCenter }
        Row {
            spacing: 4; visible: UPower.displayDevice && UPower.displayDevice.isPresent; anchors.verticalCenter: parent.verticalCenter
            Icon { name: "battery"; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage <= 1 ? UPower.displayDevice.percentage * 100 : UPower.displayDevice.percentage) + "%" : ""; font.pixelSize: 12 }
        }
        Icon { name: Sys.notifCount > 0 ? "bell" : "bell-off"; color: Sys.notifCount > 0 ? Theme.accent : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    }
}
