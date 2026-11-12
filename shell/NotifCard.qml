import Quickshell.Services.Notifications
import QtQuick
// One notification: app badge, summary/body, action buttons, hover-to-dismiss.
Rectangle {
    id: c
    required property var n
    property bool toast: false
    readonly property bool critical: n && n.urgency === NotificationUrgency.Critical
    // Notification bodies are untrusted. Allowed markup: <b> <i> <u> only; everything else is escaped (so <img>/<a>/<font> render as text).
    function sanitize(t) {
        var s = String(t || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        return s.replace(/&lt;(\/?)([biu])&gt;/gi, "<$1$2>")
    }
    readonly property string safeBody: n ? sanitize(n.body) : ""
    height: col.implicitHeight + 28
    radius: Theme.rLg - 2
    color: Theme.raised
    border.width: 1
    border.color: critical ? Theme.danger : Theme.border
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { Anim {} }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: hov.hovered ? Theme.hover : "transparent" }
    HoverHandler { id: hov }
    TapHandler { onTapped: c.toast ? Sys.hide(c.n) : c.n.dismiss() }
    Rectangle {
        id: badge
        x: 14
        y: 14
        width: 32
        height: 32
        radius: 16
        color: c.critical ? Theme.danger : Theme.overlay
        Txt { anchors.centerIn: parent; variant: "label"; text: c.n && c.n.appName ? c.n.appName.charAt(0).toUpperCase() : "!"; color: c.critical ? "#14162A" : Theme.text }
    }
    Column {
        id: col
        x: 58
        y: 14
        width: parent.width - 58 - 40
        spacing: 3
        Txt { width: parent.width; variant: "label"; font.weight: Font.DemiBold; text: c.n ? c.n.summary : "" }
        Txt { visible: text !== ""; width: parent.width; variant: "caption"; text: c.safeBody; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 4; textFormat: Text.StyledText; elide: Text.ElideRight }
        Row {
            visible: c.n && c.n.actions.length > 0
            topPadding: 6
            spacing: 8
            Repeater {
                model: c.n ? c.n.actions : []
                Btn { required property var modelData; height: 30; text: modelData.text; onClicked: { modelData.invoke(); if (c.toast) Sys.hide(c.n) } }
            }
        }
    }
    BarBtn {
        visible: hov.hovered
        x: parent.width - 36
        y: 10
        icon: "x"
        onClicked: c.toast ? Sys.hide(c.n) : c.n.dismiss()
    }
}
