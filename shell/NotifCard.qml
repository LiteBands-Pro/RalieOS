import Quickshell.Services.Notifications
import QtQuick
Rectangle {
    id: c
    required property var n
    property bool toast: false
    height: col.implicitHeight + 24
    radius: Theme.rMd; color: Theme.raised
    border.width: n && n.urgency === NotificationUrgency.Critical ? 2 : 0; border.color: Theme.danger
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { Anim {} }
    MouseArea { anchors.fill: parent; onClicked: c.toast ? Sys.hide(c.n) : c.n.dismiss() }
    Column {
        id: col; x: 12; y: 12; width: parent.width - 24; spacing: 4
        Txt { width: parent.width; text: c.n ? c.n.summary : ""; font.bold: true }
        Txt { visible: text !== ""; width: parent.width; text: c.n ? c.n.body : ""; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 4; textFormat: Text.StyledText }
        Row {
            spacing: 8; visible: c.n && c.n.actions.length > 0
            Repeater { model: c.n ? c.n.actions : []
                Btn { required property var modelData; height: 32; text: modelData.text; onClicked: { modelData.invoke(); if (c.toast) Sys.hide(c.n) } } }
        }
    }
}
