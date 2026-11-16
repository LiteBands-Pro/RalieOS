import QtQuick 2.0
import calamares.slideshow 1.0
// Flat slideshow: same palette and ease-out motion as the desktop. Animates only while installing.
Presentation {
    id: presentation
    Timer { interval: 6000; running: presentation.activatedInCalamares; repeat: true; onTriggered: presentation.goToNextSlide() }
    function slide(title, body, accent) { return { t: title, b: body, c: accent } }
    Slide {
        Rectangle { anchors.fill: parent; color: "#14162A"
            Image { source: "logo.png"; width: 160; height: 160; anchors.centerIn: parent; anchors.verticalCenterOffset: -60; fillMode: Image.PreserveAspectFit
                opacity: parent.visible ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 50; text: "Welcome to Aether OS"; color: "#EEF0F7"; font.pixelSize: 28; font.bold: true }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + 96; text: "Light as air."; color: "#7AD8CD"; font.pixelSize: 18 } }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#14162A"
            Rectangle { width: 420; height: 240; radius: 20; color: "#272A40"; border.width: 1; border.color: "#444964"; anchors.centerIn: parent
                Text { anchors.centerIn: parent; text: "Windows that stay put.\nNo surprise tiling."; horizontalAlignment: Text.AlignHCenter; color: "#EEF0F7"; font.pixelSize: 24 } } }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#14162A"
            Rectangle { width: 420; height: 240; radius: 20; color: "#272A40"; border.width: 1; border.color: "#444964"; anchors.centerIn: parent
                Text { anchors.centerIn: parent; text: "Under 500 MB at idle.\nNo telemetry. No ads."; horizontalAlignment: Text.AlignHCenter; color: "#EEF0F7"; font.pixelSize: 24 } } }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#14162A"
            Rectangle { width: 420; height: 240; radius: 20; color: "#272A40"; border.width: 1; border.color: "#444964"; anchors.centerIn: parent
                Text { anchors.centerIn: parent; text: "Snapshots before every update.\nRoll back from the boot menu."; horizontalAlignment: Text.AlignHCenter; color: "#EEF0F7"; font.pixelSize: 24 } } }
    }
}
