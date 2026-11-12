import QtQuick
// Button: primary / active (accent fill), default (raised), flat. Hover, press, keyboard-focus states included.
Rectangle {
    id: b
    property string text: ""
    property string icon: ""
    property bool active: false
    property bool flat: false
    property bool primary: false
    readonly property bool pressed: tap.pressed
    readonly property bool hovered: hov.hovered
    readonly property bool filled: primary || active
    signal clicked()
    activeFocusOnTab: true
    implicitWidth: row.implicitWidth + (text !== "" ? 28 : 24)
    implicitHeight: 40
    radius: Theme.rMd
    color: filled ? Theme.accent : flat ? "transparent" : Theme.raised
    border.width: filled || flat ? 0 : 1
    border.color: Theme.border
    scale: pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: Motion.press; easing.type: Easing.OutQuad } }
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: b.pressed ? Theme.press : b.hovered ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.fast } }
    }
    Rectangle {
        visible: b.activeFocus
        anchors.fill: parent
        anchors.margins: -3
        radius: parent.radius + 3
        color: "transparent"
        border.width: 2
        border.color: Theme.accentText
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { visible: b.icon !== ""; name: b.icon; size: 18; color: b.filled ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: b.text !== ""; variant: "label"; text: b.text; color: b.filled ? Theme.onAccent : Theme.text; anchors.verticalCenter: parent.verticalCenter }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: b.clicked() }
    Keys.onReturnPressed: b.clicked()
    Keys.onSpacePressed: b.clicked()
}
