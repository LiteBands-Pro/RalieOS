import QtQuick
Rectangle {
    id: b
    property string text: ""
    property string icon: ""
    property bool active: false
    property bool flat: false
    signal clicked()
    implicitWidth: row.implicitWidth + 24
    implicitHeight: 40
    radius: Theme.rMd
    color: active ? Theme.accent : ma.containsMouse ? Theme.border : flat ? "transparent" : Theme.raised
    Behavior on color { ColorAnimation { duration: Motion.fast } }
    Row {
        id: row; anchors.centerIn: parent; spacing: 8
        Icon { visible: b.icon !== ""; name: b.icon; size: 16; color: b.active ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: b.text !== ""; text: b.text; color: b.active ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
