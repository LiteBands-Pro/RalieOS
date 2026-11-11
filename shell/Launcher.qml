import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "Search.js" as S

PanelWindow {
    id: win
    screen: Sys.screen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aether-launcher"
    property bool shown: false
    property var clip: []
    property var results: S.query(input.text, DesktopEntries.applications.values, ToplevelManager.toplevels.values, clip)
    Component.onCompleted: { shown = true; input.forceActiveFocus() }
    function run(it) {
        if (!it) return
        Sys.launcher = false
        if (it.kind === "app") it.ref.execute()
        else if (it.kind === "win") it.ref.activate()
        else if (it.kind === "calc") Sys.sh("printf %s '" + it.ref + "' | wl-copy")
        else if (it.kind === "clip") Sys.sh("cliphist decode " + parseInt(it.ref) + " | wl-copy")
        else if (it.kind === "qs") Sys.quick(it.key)
    }
    Process { id: clipP; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: win.clip = text.split("\n") } }
    MouseArea { anchors.fill: parent; onClicked: Sys.launcher = false }
    Rectangle {
        id: card
        width: 640; height: col.implicitHeight; x: (parent.width - width) / 2; y: parent.height * 0.18
        radius: Theme.rLg; color: Theme.surface; border.width: 1; border.color: Theme.border
        opacity: win.shown ? 1 : 0; scale: win.shown ? 1 : 0.96
        Behavior on opacity { Anim {} }
        Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
        MouseArea { anchors.fill: parent }
        Column {
            id: col; width: parent.width
            Item {
                width: parent.width; height: 64
                Icon { name: "search"; size: 20; color: Theme.dim; x: 24; anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: input
                    x: 56; width: parent.width - 80; anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text; font.family: Theme.font; font.pixelSize: 18; selectionColor: Theme.accent; clip: true
                    onTextChanged: { list.currentIndex = 0; if (text === "#") clipP.running = true }
                    Keys.onEscapePressed: Sys.launcher = false
                    Keys.onDownPressed: list.currentIndex = Math.min(list.currentIndex + 1, list.count - 1)
                    Keys.onUpPressed: list.currentIndex = Math.max(list.currentIndex - 1, 0)
                    Keys.onReturnPressed: win.run(win.results[list.currentIndex])
                    Keys.onEnterPressed: win.run(win.results[list.currentIndex])
                    Txt { visible: !input.text; text: "Search · = calc · 5 km to mi · > actions · @ windows · # clipboard"; color: Theme.dim; font.pixelSize: 16; width: parent.width }
                }
            }
            ListView {
                id: list
                width: parent.width; height: Math.min(count, 8) * 48; clip: true; interactive: false
                model: win.results
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: list.width; height: 48
                    color: ListView.isCurrentItem ? Theme.raised : "transparent"
                    Item {
                        x: 24; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter
                        Icon { visible: !!modelData.glyph; anchors.centerIn: parent; name: modelData.glyph || ""; size: 20; color: Theme.accent }
                        Image { visible: !modelData.glyph; anchors.fill: parent; sourceSize: Qt.size(48, 48); source: modelData.glyph ? "" : Quickshell.iconPath(modelData.icon || "", "application-x-executable") }
                    }
                    Column {
                        x: 64; width: parent.width - 88; anchors.verticalCenter: parent.verticalCenter
                        Txt { width: parent.width; text: modelData.title }
                        Txt { width: parent.width; visible: text !== ""; text: modelData.sub; color: Theme.dim; font.pixelSize: 12 }
                    }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: list.currentIndex = index; onClicked: win.run(modelData) }
                }
            }
        }
    }
}
