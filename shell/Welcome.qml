import Quickshell
import QtQuick
import "palette.js" as P
// First-run "Welcome to Aether": 5 screens.
FloatingWindow {
    id: win
    title: "Welcome to Aether"
    visible: true
    color: Theme.bg
    implicitWidth: 600; implicitHeight: 460
    minimumSize: Qt.size(600, 460); maximumSize: Qt.size(600, 460)
    property int step: 0
    function finish() { Settings.firstRunDone = true }
    onVisibleChanged: if (!visible) finish()
    Column {
        x: 40; y: 40; width: parent.width - 80; spacing: 24
        Image { source: "file:///usr/share/aether/brand/aether-lockup.png"; width: 240; fillMode: Image.PreserveAspectFit; sourceSize.width: 480 }
        Column { visible: win.step === 0; spacing: 16; Txt { text: "Choose your look"; font.pixelSize: 20; font.bold: true }
            Seg { options: [{ v: "auto", t: "Auto" }, { v: "dark", t: "Dark" }, { v: "light", t: "Light" }]; value: Settings.theme; onPick: v => Settings.theme = v } }
        Column { visible: win.step === 1; spacing: 16; Txt { text: "Pick an accent"; font.pixelSize: 20; font.bold: true }
            Flow { width: 480; spacing: 8
                Repeater { model: Object.keys(P.accents)
                    Rectangle { required property string modelData; width: 48; height: 48; radius: 24; color: P.accents[modelData].hex; border.width: Settings.accent === modelData ? 3 : 0; border.color: Theme.text
                        MouseArea { anchors.fill: parent; onClicked: Settings.accent = modelData } } } } }
        Column { visible: win.step === 2; spacing: 16; Txt { text: "Where should the dock live?"; font.pixelSize: 20; font.bold: true }
            Seg { options: [{ v: "bottom", t: "Bottom" }, { v: "left", t: "Left" }, { v: "right", t: "Right" }]; value: Settings.dock; onPick: v => Settings.dock = v } }
        Column { visible: win.step === 3; spacing: 16; Txt { text: "Privacy"; font.pixelSize: 20; font.bold: true }
            Btn { text: "Show mic / camera / screen-share indicators"; active: Settings.privacyIndicators; onClicked: Settings.privacyIndicators = !Settings.privacyIndicators }
            Btn { text: "Lock screen after 5 minutes idle"; active: Settings.autoLock; onClicked: Settings.autoLock = !Settings.autoLock }
            Txt { text: "Aether has no telemetry and no ads."; color: Theme.dim } }
        Column { visible: win.step === 4; spacing: 16; Txt { text: "You're all set"; font.pixelSize: 20; font.bold: true }
            Txt { text: "Super+Space opens the launcher. Alt+Tab switches windows. Change anything later in Settings."; color: Theme.dim; width: 480; wrapMode: Text.Wrap } }
    }
    Row { anchors { left: parent.left; bottom: parent.bottom; margins: 40 }; spacing: 8
        Repeater { model: 5; Rectangle { required property int index; width: index === win.step ? 24 : 8; height: 8; radius: 4; color: index === win.step ? Theme.accent : Theme.border; Behavior on width { Anim {} } } } }
    Row { anchors { right: parent.right; bottom: parent.bottom; margins: 32 }; spacing: 8
        Btn { visible: win.step > 0; text: "Back"; onClicked: win.step-- }
        Btn { text: win.step < 4 ? "Next" : "Done"; active: true; onClicked: { if (win.step < 4) win.step++; else win.finish() } } }
}
