import Quickshell
import Quickshell.Wayland
import QtQuick
// Optional desktop widget (off by default): large clock on the wallpaper layer.
PanelWindow {
    required property var modelData
    screen: modelData
    anchors {
        left: true
        top: true
    }
    margins {
        left: 56
        top: 80
    }
    implicitWidth: 420
    implicitHeight: 170
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "aether-widgets"
    SystemClock { id: clk; precision: SystemClock.Minutes }
    Column {
        Txt { variant: "clock"; color: Theme.onPhoto; text: Qt.formatDateTime(clk.date, "HH:mm") }
        Txt { variant: "title"; font.weight: Font.Normal; color: Theme.onPhotoDim; text: Qt.formatDateTime(clk.date, "dddd, d MMMM") }
    }
}
