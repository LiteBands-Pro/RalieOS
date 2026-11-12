import QtQuick
// Settings row: label + optional sub-label on the left, controls on the right, hairline below.
Item {
    id: r
    property string label: ""
    property string sub: ""
    property bool sep: true
    default property alias control: slot.data
    width: parent ? parent.width : 0
    implicitHeight: Math.max(56, tcol.implicitHeight + 20)
    Column {
        id: tcol
        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Txt { width: parent.width; variant: "label"; text: r.label }
        Txt { visible: r.sub !== ""; width: parent.width; variant: "caption"; text: r.sub; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideNone }
    }
    Row { id: slot; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 8 }
    Rectangle { visible: r.sep; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border }
}
