import Quickshell
import Quickshell.Wayland
import QtQuick
// Optional desktop widget (off by default): large clock on the wallpaper layer.
PanelWindow {
    required property var modelData
    screen: modelData
    anchors { left: true; top: true }
    margins { left: 48; top: 72 }
    implicitWidth: 360; implicitHeight: 140
    color: "transparent"; exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aether-widgets"
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column { Txt { text: Qt.formatDateTime(clk.date, "HH:mm"); font.pixelSize: 72; font.bold: true } Txt { text: Qt.formatDateTime(clk.date, "dddd, d MMMM"); color: Theme.dim; font.pixelSize: 18 } }
}
