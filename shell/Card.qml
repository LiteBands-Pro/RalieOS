import QtQuick
// Grouped surface with a hairline border. Children are laid out in a column.
Rectangle {
    id: c
    default property alias content: col.data
    property int pad: 16
    property int gap: 0
    implicitHeight: col.implicitHeight + pad * 2
    color: Theme.surface
    radius: Theme.rLg
    border.width: 1
    border.color: Theme.border
    Column { id: col; x: c.pad; y: c.pad; width: c.width - c.pad * 2; spacing: c.gap }
}
