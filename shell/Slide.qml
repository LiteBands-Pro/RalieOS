import QtQuick
// Slider: 6px track, 20px knob, hover/press scale, keyboard arrows. value is 0..1.
Item {
    id: s
    property real value: 0
    signal moved(real v)
    signal released(real v)
    implicitHeight: 28
    activeFocusOnTab: true
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.overlay
        Rectangle { width: Math.max(6, parent.width * s.value); height: 6; radius: 3; color: Theme.accent }
    }
    Rectangle {
        id: knob
        x: (s.width - width) * s.value
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: 10
        color: "#FFFFFF"
        border.width: 1
        border.color: s.activeFocus ? Theme.accentText : Theme.border
        scale: ma.pressed ? 1.12 : hov.hovered ? 1.06 : 1
        Behavior on scale { NumberAnimation { duration: Motion.press; easing.type: Easing.OutQuad } }
    }
    HoverHandler { id: hov }
    MouseArea {
        id: ma
        anchors.fill: parent
        function v(m) { return Math.max(0, Math.min(1, m.x / width)) }
        onPressed: m => s.moved(v(m))
        onPositionChanged: m => { if (pressed) s.moved(v(m)) }
        onReleased: m => s.released(v(m))
    }
    Keys.onLeftPressed: s.moved(Math.max(0, s.value - 0.05))
    Keys.onRightPressed: s.moved(Math.min(1, s.value + 0.05))
}
