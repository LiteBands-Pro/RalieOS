import QtQuick
// Soft elevation: stacked translucent rounded rects behind a card (no shader, no offscreen buffer, zero idle cost).
// Place it BEFORE the card and anchor.fill the card; the window must have transparent room around the card:
// `spread` (px) is how far the shadow reaches, so keep spread (+ the y offset) smaller than the free margin or the shadow is cut into a hard rectangle.
Item {
    id: e
    property real radius: 16
    property int level: 2
    property real spread: level * 9
    property real strength: Theme.dark ? 0.30 : 0.13
    readonly property int steps: 12            // many thin layers = smooth falloff (6 thick ones showed as visible rings)
    Repeater {
        model: e.steps
        Rectangle {
            required property int index
            readonly property real grow: (index + 1) * e.spread / e.steps
            x: -grow
            y: -grow + e.level * 2.5
            width: e.width + grow * 2
            height: e.height + grow * 2
            radius: e.radius + grow
            color: Qt.rgba(0, 0, 0, e.strength * 2.5 / e.steps * (1 - index / e.steps))
        }
    }
}
