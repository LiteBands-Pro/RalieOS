import QtQuick
Item {
    id: root
    property var cfg: ({ a: 1, b: [1, 2] })
    anchors {
        left: parent.left
        right: parent.right
    }
    Row { spacing: 8; Rectangle { color: "red"; radius: 4 } }
}
