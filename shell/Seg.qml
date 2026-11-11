import QtQuick
// Segmented control. options: [{v:"x", t:"Label"}]
Row {
    id: g
    property var options: []
    property string value: ""
    signal pick(string v)
    spacing: 8
    Repeater {
        model: g.options
        Btn { required property var modelData; text: modelData.t; active: g.value === modelData.v; onClicked: g.pick(modelData.v) }
    }
}
