import QtQuick
// Switch. The parent owns the state: onToggled: v => Settings.x = v
Rectangle {
    id: t
    property bool checked: false
    signal toggled(bool v)
    implicitWidth: 44
    implicitHeight: 26
    radius: 13
    activeFocusOnTab: true
    color: checked ? Theme.accent : Theme.overlay
    Behavior on color { ColorAnimation { duration: Motion.fast } }
    Rectangle {
        x: t.checked ? parent.width - width - 3 : 3
        y: 3
        width: 20
        height: 20
        radius: 10
        color: "#FFFFFF"
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
    }
    Rectangle { visible: t.activeFocus; anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3; color: "transparent"; border.width: 2; border.color: Theme.accentText }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: t.toggled(!t.checked) }
    Keys.onSpacePressed: t.toggled(!t.checked)
    Keys.onReturnPressed: t.toggled(!t.checked)
}
