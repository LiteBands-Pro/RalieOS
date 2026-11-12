import QtQuick
// 28px icon button for the top bar (hover plate, optional badge dot).
Rectangle {
    id: b
    property string icon: ""
    property color tint: Theme.text
    property bool dot: false
    signal clicked()
    implicitWidth: 28
    implicitHeight: 28
    radius: 10
    color: hov.hovered ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: Motion.fast } }
    Icon { anchors.centerIn: parent; name: b.icon; size: 18; color: b.tint }
    Rectangle { visible: b.dot; x: parent.width - 10; y: 4; width: 7; height: 7; radius: 3.5; color: Theme.accent; border.width: 1; border.color: Theme.surface }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: b.clicked() }
}
