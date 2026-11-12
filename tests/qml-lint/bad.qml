import QtQuick
Item {
    id: Root
    readonly property real L: 1
    property string state: "x"
    Row {
        anchors { left: parent.left; right: parent.right }; spacing: 8
        Rectangle { border { width: 1; color: "red" }; radius: 4 }
        Text { font { pixelSize: 12 }; text: "x" }
        Mystery { }
    }
    Rectangle { id: a }
    Rectangle { id: a; color: { return "red"; } }
    Item { function f() { if (true) { return 1; }; } }
}
