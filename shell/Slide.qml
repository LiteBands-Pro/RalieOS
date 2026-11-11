import QtQuick
Item {
    id: s
    property real value: 0
    signal moved(real v)
    signal released(real v)
    implicitHeight: 24
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: Theme.border
        Rectangle { width: parent.width * s.value; height: 8; radius: 4; color: Theme.accent } }
    Rectangle { x: (s.width - 16) * s.value; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: Theme.text }
    MouseArea {
        anchors.fill: parent
        function v(m) { return Math.max(0, Math.min(1, m.x / width)) }
        onPressed: m => s.moved(v(m))
        onPositionChanged: m => { if (pressed) s.moved(v(m)) }
        onReleased: m => s.released(v(m))
    }
}
