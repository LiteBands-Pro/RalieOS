import QtQuick
// Segmented control: raised track with a thumb that slides on the shared spring curve.
// options: [{v: "value", t: "Label"}]
Rectangle {
    id: g
    property var options: []
    property string value: ""
    property int itemHeight: 32
    property bool fill: false             // stretch segments to the control width
    signal pick(string v)
    implicitHeight: itemHeight + 8
    implicitWidth: row.implicitWidth + 8
    radius: Theme.rMd
    color: Theme.raised
    border.width: 1
    border.color: Theme.border
    readonly property int idx: { for (var i = 0; i < options.length; i++) if (options[i].v === value) return i; return -1 }
    Rectangle {
        id: thumb
        readonly property Item cur: g.idx >= 0 && rep.count > 0 ? rep.itemAt(g.idx) : null
        visible: cur !== null
        x: cur ? cur.x + 4 : 4
        y: 4
        width: cur ? cur.width : 0
        height: g.itemHeight
        radius: Theme.rSm + 2
        color: Theme.thumb
        border.width: 1
        border.color: Theme.border
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
        Behavior on width { Anim {} }
    }
    Row {
        id: row
        x: 4
        y: 4
        Repeater {
            id: rep
            model: g.options
            Item {
                required property var modelData
                width: g.fill ? (g.width - 8) / Math.max(1, g.options.length) : lab.implicitWidth + 28
                height: g.itemHeight
                Txt { id: lab; anchors.centerIn: parent; variant: "label"; text: modelData.t; color: g.value === modelData.v ? Theme.text : Theme.dim }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: g.pick(modelData.v) }
            }
        }
    }
}
