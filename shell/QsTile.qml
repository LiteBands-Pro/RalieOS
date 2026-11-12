import QtQuick
// Quick-settings tile: icon badge + label + state line.
Rectangle {
    id: t
    property string label: ""
    property string detail: ""
    property string icon: ""
    property bool on: false
    signal clicked()
    width: 168
    height: 60
    radius: Theme.rMd + 2
    color: on ? Theme.accent : Theme.raised
    border.width: on ? 0 : 1
    border.color: Theme.border
    scale: tap.pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: Motion.press; easing.type: Easing.OutQuad } }
    Behavior on color { ColorAnimation { duration: Motion.fast } }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: tap.pressed ? Theme.press : hov.hovered ? Theme.hover : "transparent" }
    Rectangle {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: t.on ? Qt.rgba(0, 0, 0, 0.14) : Theme.overlay
        Icon { anchors.centerIn: parent; name: t.icon; size: 18; color: t.on ? Theme.onAccent : Theme.text }
    }
    Column {
        x: 56
        width: parent.width - 66
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Txt { width: parent.width; variant: "label"; text: t.label; color: t.on ? Theme.onAccent : Theme.text }
        Txt { width: parent.width; variant: "caption"; text: t.detail; color: t.on ? Theme.onAccent : Theme.dim; opacity: t.on ? 0.8 : 1 }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: t.clicked() }
}
