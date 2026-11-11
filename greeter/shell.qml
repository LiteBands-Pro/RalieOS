import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import QtQuick
// Aether login screen: runs under `cage` as the greetd greeter. Same flat look and motion as the desktop.
FloatingWindow {
    id: win
    visible: true
    color: Theme.bg
    property string stage: "user"     // user -> password -> launching
    property string err: ""
    property bool shown: false
    Component.onCompleted: { shown = true; user.forceActiveFocus() }
    FileView { path: "/var/cache/aether-greeter/lastuser"; printErrors: false; onLoaded: { user.text = text().trim(); if (user.text) win.begin() } }
    function begin() { if (!user.text) return; err = ""; Greetd.createSession(user.text); stage = "password"; pw.forceActiveFocus() }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) { if (!responseRequired) Greetd.respond("") }
        function onAuthFailure(message) { win.err = "Wrong password"; pw.text = ""; Greetd.cancelSession(); win.begin() }
        function onReadyToLaunch() {
            win.stage = "launching"
            Quickshell.execDetached(["sh", "-c", "printf %s '" + user.text.replace(/[^A-Za-z0-9._-]/g, "") + "' > /var/cache/aether-greeter/lastuser"])
            Greetd.launch(["sh", "-c", "command -v start-hyprland >/dev/null && exec start-hyprland || exec Hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland"], true)
        }
    }
    Column {
        anchors.centerIn: parent; spacing: 24; width: 360
        opacity: win.shown ? 1 : 0
        Behavior on opacity { Anim {} }
        Image { source: "file:///usr/share/aether/brand/aether-mark-256.png"; width: 96; height: 96; sourceSize: Qt.size(256, 256); anchors.horizontalCenter: parent.horizontalCenter }
        Txt { text: "Welcome"; font.pixelSize: 24; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
        Rectangle { width: parent.width; height: 48; radius: 24; color: Theme.raised; border.width: 2; border.color: user.activeFocus ? Theme.accent : Theme.border
            TextInput { id: user; anchors.fill: parent; anchors.margins: 14; color: Theme.text; font.family: Theme.font; font.pixelSize: 16; horizontalAlignment: TextInput.AlignHCenter; enabled: win.stage === "user"
                onAccepted: win.begin(); Txt { visible: !user.text; anchors.centerIn: parent; text: "Username"; color: Theme.dim } } }
        Rectangle { visible: win.stage !== "user"; width: parent.width; height: 48; radius: 24; color: Theme.raised; border.width: 2; border.color: win.err ? Theme.danger : pw.activeFocus ? Theme.accent : Theme.border
            TextInput { id: pw; anchors.fill: parent; anchors.margins: 14; echoMode: TextInput.Password; passwordCharacter: "●"; color: Theme.text; font.family: Theme.font; font.pixelSize: 16; horizontalAlignment: TextInput.AlignHCenter
                onAccepted: { Greetd.respond(text); text = "" } Txt { visible: !pw.text; anchors.centerIn: parent; text: "Password"; color: Theme.dim } } }
        Txt { text: win.err; color: Theme.danger; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
