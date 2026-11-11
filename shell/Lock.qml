import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
// Session lock: password via PAM + parallel fingerprint context.
Scope {
    id: s
    property string msg: ""
    property int fpTries: 0
    function done() { Sys.locked = false; msg = ""; pw.abort(); fp.abort(); Sys.sfx("unlock") }
    SystemClock { id: clk; precision: SystemClock.Minutes }
    PamContext {
        id: pw; config: "aether-lock"
        onCompleted: r => { if (r === PamResult.Success) s.done(); else { s.msg = "Wrong password"; pw.start() } }
    }
    PamContext {
        id: fp; config: "aether-lock-fp"
        onCompleted: r => { if (r === PamResult.Success) s.done(); else if (Sys.locked && ++s.fpTries < 3) fp.start() }
    }
    WlSessionLock {
        locked: Sys.locked
        onLockedChanged: if (locked) { s.msg = ""; s.fpTries = 0; pw.start(); fp.start() }
        WlSessionLockSurface {
            color: Theme.bg
            Item {
                anchors.fill: parent
                Image { source: "file:///usr/share/aether/brand/aether-mark-128.png"; width: 64; height: 64; sourceSize: Qt.size(128, 128); anchors { horizontalCenter: parent.horizontalCenter; bottom: tm.top; bottomMargin: 24 } }
                Txt { id: tm; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height * 0.36; font.pixelSize: 96; text: Qt.formatDateTime(clk.date, "HH:mm") }
                Txt { anchors { horizontalCenter: parent.horizontalCenter; top: tm.bottom }; color: Theme.dim; font.pixelSize: 18; text: Qt.formatDateTime(clk.date, "dddd, d MMMM") }
                Rectangle {
                    width: 320; height: 48; radius: 24; color: Theme.raised; border.width: 2; border.color: s.msg ? Theme.danger : Theme.border
                    anchors { horizontalCenter: parent.horizontalCenter; top: tm.bottom; topMargin: 72 }
                    TextInput {
                        id: inp; anchors.fill: parent; anchors.margins: 14; echoMode: TextInput.Password; passwordCharacter: "●"
                        color: Theme.text; font.family: Theme.font; font.pixelSize: 16; horizontalAlignment: TextInput.AlignHCenter
                        Component.onCompleted: forceActiveFocus()
                        onAccepted: { if (pw.responseRequired) { pw.respond(text); text = "" } }
                        Txt { visible: !inp.text; anchors.centerIn: parent; text: "Password"; color: Theme.dim }
                    }
                }
                Txt { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 }; text: s.msg; color: Theme.danger }
            }
        }
    }
}
