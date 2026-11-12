import QtQuick
// Soft elevation: stacked translucent rounded rects behind a card (no shader, no offscreen buffer, zero idle cost).
// Place it BEFORE the card and anchor.fill the card; the window must have transparent room around the card.
Item {
    id: e
    property real radius: 16
    property int level: 2
    property real strength: Theme.dark ? 0.30 : 0.13
    Repeater {
        model: 6
        Rectangle {
            required property int index
            readonly property real grow: (index + 1) * e.level * 1.5
            x: -grow
            y: -grow + e.level * 2.5
            width: e.width + grow * 2
            height: e.height + grow * 2
            radius: e.radius + grow
            color: Qt.rgba(0, 0, 0, e.strength / (index * 0.8 + 2.2))
        }
    }
}
