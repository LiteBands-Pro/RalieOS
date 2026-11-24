import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import QtQuick
// Ralie login screen: runs under `cage` as the greetd greeter. Photo background, same flat look and motion as the desktop.
FloatingWindow {
    id: win
    visible: true
    color: Theme.bg
    property string stage: "user"     // user -> password -> launching
    property string err: ""
    property bool shown: false
    Component.onCompleted: { shown = true; user.forceActiveFocus() }
    FileView { path: "/var/cache/ralie-greeter/lastuser"; printErrors: false; onLoaded: { user.text = text().trim(); if (user.text) win.begin() } }
    function back() { Greetd.cancelSession(); err = ""; pw.text = ""; user.text = ""; stage = "user"; user.forceActiveFocus()
        Quickshell.execDetached(["rm", "-f", "/var/cache/ralie-greeter/lastuser"]) }
    function begin() { if (!user.text) return; err = ""; Greetd.createSession(user.text); stage = "password"; pw.forceActiveFocus() }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) { if (!responseRequired) Greetd.respond("") }
        function onAuthFailure(message) { var u = user.text; win.back(); user.text = u; win.err = "Wrong username or password."; }
        function onReadyToLaunch() {
            win.stage = "launching"
            Quickshell.execDetached(["sh", "-c", "printf %s '" + user.text.replace(/[^A-Za-z0-9._-]/g, "") + "' > /var/cache/ralie-greeter/lastuser"])
            Greetd.launch(["ralie-session", "hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland"], true)
        }
    }
    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false; source: "file://" + Settings.photo; sourceSize: Qt.size(parent.width, parent.height) }
    Rectangle { anchors.fill: parent; color: "#0A0C1A"; opacity: 0.45 }
    Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 28; variant: "caption"; color: Theme.onPhoto; opacity: 0.7; text: "Ralie OS  ·  Light as air" }
    Item {
        id: stack
        anchors.centerIn: parent
        width: 360
        height: 420
        opacity: win.shown ? 1 : 0
        Behavior on opacity { Anim {} }
        Rectangle {
            id: avatar
            width: 88
            height: 88
            radius: 44
            color: Theme.glass
            border.width: 1
            border.color: Theme.glassLine
            anchors.horizontalCenter: parent.horizontalCenter
            Image { anchors.centerIn: parent; width: 48; height: 48; sourceSize: Qt.size(128, 128); source: "file:///usr/share/ralie/brand/ralie-mark-128.png" }
        }
        Txt { id: hello; anchors.horizontalCenter: parent.horizontalCenter; anchors.top: avatar.bottom; anchors.topMargin: 20; variant: "heading"; color: Theme.onPhoto; text: win.stage === "user" ? "Welcome" : user.text }
        Rectangle {
            id: uField
            visible: win.stage === "user"
            anchors.top: hello.bottom
            anchors.topMargin: 24
            width: parent.width
            height: 52
            radius: 26
            color: Theme.glass
            border.width: user.activeFocus ? 2 : 1
            border.color: user.activeFocus ? Theme.onPhoto : Theme.glassLine
            TextInput {
                id: user
                anchors.fill: parent
                anchors.margins: 14
                color: Theme.onPhoto
                font.family: Theme.font
                font.pixelSize: 16
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                onAccepted: win.begin()
                Txt { visible: !user.text; anchors.centerIn: parent; text: "Username"; color: Theme.onPhotoDim }
            }
        }
        Rectangle {
            id: pField
            visible: win.stage !== "user"
            anchors.top: hello.bottom
            anchors.topMargin: 24
            width: parent.width
            height: 52
            radius: 26
            color: Theme.glass
            border.width: pw.activeFocus ? 2 : 1
            border.color: win.err ? Theme.danger : pw.activeFocus ? Theme.onPhoto : Theme.glassLine
            TextInput {
                id: pw
                anchors.fill: parent
                anchors.margins: 14
                echoMode: TextInput.Password
                passwordCharacter: "●"
                color: Theme.onPhoto
                font.family: Theme.font
                font.pixelSize: 16
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                onAccepted: { Greetd.respond(text); text = "" }
                Txt { visible: !pw.text; anchors.centerIn: parent; text: "Password"; color: Theme.onPhotoDim }
            }
        }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: pField.bottom; anchors.topMargin: 16; variant: "label"; text: win.err; color: "#FF9A93" }
        Txt {
            id: notYou
            visible: win.stage === "password"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: pField.bottom
            anchors.topMargin: 52
            variant: "label"
            text: "Not you?"
            color: Theme.onPhotoDim
            TapHandler { onTapped: win.back() }
        }
    }
}
