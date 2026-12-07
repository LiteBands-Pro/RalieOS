import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import QtQuick
// Top bar: three floating islands (workspaces + title | clock | status). The window itself is transparent.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barH
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Theme.barH
    color: "transparent"
    // Input region = the three islands only; the transparent gaps and margins around them pass clicks through to the windows underneath.
    mask: Region {
        item: leftIsland
        Region { item: clockIsland }
        Region { item: rightIsland }
    }
    WlrLayershell.namespace: "ralie-bar"
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property var batt: UPower.displayDevice
    readonly property int battPct: batt ? Math.round(batt.percentage <= 1 ? batt.percentage * 100 : batt.percentage) : 0

    // ---- left island
    Rectangle {
        id: leftIsland
        x: 12
        y: 8
        height: 32
        width: leftRow.implicitWidth + 24
        radius: 16
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        Row {
            id: leftRow
            anchors.centerIn: parent
            spacing: 12
            Image {
                width: 20
                height: 20
                sourceSize: Qt.size(48, 48)
                source: "file:///usr/share/ralie/brand/ralie-mark-48.png"
                anchors.verticalCenter: parent.verticalCenter
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Sys.toggle("overview") }
            }
            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: Hyprland.workspaces
                    Rectangle {
                        required property var modelData
                        visible: modelData.id > 0
                        width: modelData.focused ? 22 : 8
                        height: 8
                        radius: 4
                        color: modelData.focused ? Theme.accent : pill.hovered ? Theme.faint : Theme.overlay
                        Behavior on width { Anim { easing.bezierCurve: Motion.spring } }
                        HoverHandler { id: pill; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Hyprland.dispatch("workspace " + modelData.id) }
                    }
                }
            }
            Rectangle { visible: titleTxt.text !== ""; width: 1; height: 14; color: Theme.border; anchors.verticalCenter: parent.verticalCenter }
            Txt {
                id: titleTxt
                variant: "label"
                color: Theme.dim
                text: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
                width: Math.min(implicitWidth, 240)
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ---- center island: clock
    Rectangle {
        id: clockIsland
        anchors.horizontalCenter: parent.horizontalCenter
        y: 8
        height: 32
        width: clockRow.implicitWidth + 28
        radius: 16
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        Rectangle { anchors.fill: parent; radius: parent.radius; color: clockHov.hovered ? Theme.hover : "transparent" }
        Row {
            id: clockRow
            anchors.centerIn: parent
            spacing: 8
            Txt { text: Qt.formatDateTime(clk.date, "HH:mm"); font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.faint; anchors.verticalCenter: parent.verticalCenter }
            Txt { variant: "label"; text: Qt.formatDateTime(clk.date, "ddd d MMM"); color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        }
        HoverHandler { id: clockHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: Sys.togglePanel("notifs") }
    }

    // ---- right island: status
    Rectangle {
        id: rightIsland
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 8
        height: 32
        width: rightRow.implicitWidth + 16
        radius: 16
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        Row {
            id: rightRow
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: Settings.privacyIndicators ? Sys.privacy : []
                Rectangle {
                    required property var modelData
                    width: 24
                    height: 24
                    radius: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData.kind === "screen" ? Theme.danger : modelData.kind === "camera" ? Theme.ok : Theme.warn
                    Icon { anchors.centerIn: parent; size: 14; color: "#14162A"; name: modelData.kind === "mic" ? "mic" : modelData.kind === "camera" ? "camera" : "screen" }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: modelData.kind === "mic" ? Sys.toggleMic() : modelData.kind === "camera" ? Sys.toggleCam() : Sys.killScreen() }
                }
            }
            Btn { visible: Sys.snapshotBoot; height: 24; flat: true; icon: "history"; text: "Restore"; anchors.verticalCenter: parent.verticalCenter; onClicked: Sys.run(["pkexec", "/usr/lib/ralie/ralie-restore"]) }
            BarBtn { visible: Sys.dnd; icon: "moon"; tint: Theme.dim; onClicked: Sys.togglePanel("quick") }
            BarBtn { visible: Sys.wifi; icon: "wifi"; onClicked: Sys.togglePanel("net") }
            BarBtn { visible: Sys.bt; icon: "bluetooth"; onClicked: Sys.togglePanel("net") }
            BarBtn { icon: Sys.sink && Sys.sink.audio && Sys.sink.audio.muted ? "volume-mute" : "volume"; onClicked: Sys.togglePanel("quick") }
            Rectangle {
                visible: win.batt && win.batt.isPresent
                height: 28
                width: battRow.implicitWidth + 12
                radius: 10
                color: battHov.hovered ? Theme.hover : "transparent"
                anchors.verticalCenter: parent.verticalCenter
                Row {
                    id: battRow
                    anchors.centerIn: parent
                    spacing: 4
                    Icon { name: "battery"; size: 18; color: win.battPct <= 15 ? Theme.danger : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                    Txt { variant: "caption"; font.weight: Font.Medium; text: win.battPct + "%"; anchors.verticalCenter: parent.verticalCenter }
                }
                HoverHandler { id: battHov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Sys.togglePanel("quick") }
            }
            BarBtn { icon: Sys.notifCount > 0 ? "bell" : "bell-off"; dot: Sys.notifCount > 0; tint: Sys.notifCount > 0 ? Theme.text : Theme.dim; onClicked: Sys.togglePanel("notifs") }
            BarBtn { icon: "sliders"; onClicked: Sys.togglePanel("quick") }
        }
    }
}
