import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
// Session lock: wallpaper photo + dim, large clock, password via PAM with a parallel fingerprint context.
Scope {
    id: s
    property string msg: ""
    property int fpTries: 0
    function done() { Sys.locked = false; msg = ""; pw.abort(); fp.abort(); Sys.sfx("unlock") }
    SystemClock { id: clk; precision: SystemClock.Minutes }
    PamContext {
        id: pw
        config: "aether-lock"
        onCompleted: r => { if (!Sys.locked) return; if (r === PamResult.Success) s.done(); else { s.msg = "Wrong password. Try again."; pw.start() } }
    }
    PamContext {
        id: fp
        config: "aether-lock-fp"
        onCompleted: r => { if (r === PamResult.Success) s.done(); else if (Sys.locked && ++s.fpTries < 3) fp.start() }
    }
    WlSessionLock {
        locked: Sys.locked
        onLockedChanged: if (locked) { s.msg = ""; s.fpTries = 0; pw.start(); fp.start() }
        WlSessionLockSurface {
            id: surf
            color: Theme.bg
            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                source: "file://" + Settings.photo
                sourceSize: Qt.size(surf.width * 1, surf.height * 1)
            }
            Rectangle { anchors.fill: parent; color: "#0A0C1A"; opacity: 0.50 }
            Item {
                anchors.fill: parent
                Rectangle {
                    id: avatar
                    width: 72
                    height: 72
                    radius: 36
                    color: Theme.glass
                    border.width: 1
                    border.color: Theme.glassLine
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.22
                    Image { anchors.centerIn: parent; width: 40; height: 40; sourceSize: Qt.size(96, 96); source: "file:///usr/share/aether/brand/aether-mark-128.png" }
                }
                Txt { id: tm; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: avatar.bottom; anchors.topMargin: 16; variant: "clock"; color: Theme.onPhoto; text: Qt.formatDateTime(clk.date, "HH:mm") }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: tm.bottom; variant: "title"; font.weight: Font.Normal; color: Theme.onPhotoDim; text: Qt.formatDateTime(clk.date, "dddd, d MMMM") }
                Rectangle {
                    id: field
                    width: 340
                    height: 52
                    radius: 26
                    color: Theme.glass
                    border.width: inp.activeFocus ? 2 : 1
                    border.color: s.msg ? Theme.danger : inp.activeFocus ? Theme.onPhoto : Theme.glassLine
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.62
                    TextInput {
                        id: inp
                        anchors.fill: parent
                        anchors.margins: 14
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        color: Theme.onPhoto
                        font.family: Theme.font
                        font.pixelSize: 16
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: { if (pw.responseRequired) { pw.respond(text); text = "" } }
                        Txt { visible: !inp.text; anchors.centerIn: parent; text: "Enter password"; color: Theme.onPhotoDim }
                    }
                }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: field.bottom; anchors.topMargin: 16; variant: "label"; text: s.msg; color: "#FF9A93" }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 40; variant: "caption"; text: "Touch the fingerprint reader or type your password"; color: Theme.onPhotoDim }
            }
        }
    }
}
