import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "Search.js" as S
// Launcher / command palette: apps, calculator, unit converter, quick actions, windows, clipboard.
PanelWindow {
    id: win
    screen: Sys.screen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "aether-launcher"
    property bool shown: false
    property var clip: []
    property var results: S.query(input.text, DesktopEntries.applications.values, ToplevelManager.toplevels.values, clip)
    Component.onCompleted: { shown = true; input.forceActiveFocus() }
    function launchApp(e) {
        if (e.runInTerminal) Quickshell.execDetached(["foot", "-e"].concat(e.command))
        else e.execute()
    }
    function run(it) {
        if (!it) return
        // act FIRST, close afterwards: closing unloads this window, and code that runs after the unload can silently do nothing
        if (it.kind === "app") launchApp(it.ref)
        else if (it.kind === "win") it.ref.activate()
        else if (it.kind === "calc") Quickshell.execDetached(["wl-copy", "--", String(it.ref)])
        else if (it.kind === "clip") Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", String(parseInt(it.ref))])
        else if (it.kind === "qs") Qt.callLater(Sys.quick, it.key)
        Qt.callLater(function() { Sys.launcher = false })
    }
    Process { id: clipP; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: win.clip = text.split("\n") } }
    Rectangle { anchors.fill: parent; color: Theme.scrim; opacity: win.shown ? 1 : 0; Behavior on opacity { Anim {} } }
    MouseArea { anchors.fill: parent; onClicked: Sys.launcher = false }

    Elev { anchors.fill: card; radius: card.radius; level: 3 }
    Rectangle {
        id: card
        width: Math.min(720, win.width - 64)
        height: col.implicitHeight
        x: (parent.width - width) / 2
        y: Math.max(48, parent.height * 0.15)
        radius: Theme.rXl
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        opacity: win.shown ? 1 : 0
        scale: win.shown ? 1 : 0.97
        transformOrigin: Item.Top
        Behavior on opacity { Anim {} }
        Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
        MouseArea { anchors.fill: parent }
        Column {
            id: col
            width: parent.width
            Item {
                width: parent.width
                height: 72
                Icon { name: "search"; size: 22; color: Theme.dim; x: 24; anchors.verticalCenter: parent.verticalCenter }
                TextInput {
                    id: input
                    x: 62
                    width: parent.width - 90
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: 20
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.onAccent
                    clip: true
                    onTextChanged: { list.currentIndex = 0; if (text === "#") clipP.running = true }
                    Keys.onEscapePressed: Sys.launcher = false
                    Keys.onDownPressed: list.currentIndex = Math.min(list.currentIndex + 1, list.count - 1)
                    Keys.onUpPressed: list.currentIndex = Math.max(list.currentIndex - 1, 0)
                    Keys.onReturnPressed: win.run(win.results[list.currentIndex])
                    Keys.onEnterPressed: win.run(win.results[list.currentIndex])
                    Txt { visible: !input.text; width: parent.width; text: "Search apps, files, windows…"; font.pixelSize: 20; color: Theme.faint }
                }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.border }
            ListView {
                id: list
                width: parent.width
                height: Math.min(count, 7) * 56 + (count > 0 ? 16 : 0)
                topMargin: 8
                bottomMargin: 8
                clip: true
                interactive: false
                model: win.results
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool cur: ListView.isCurrentItem
                    width: list.width
                    height: 56
                    Rectangle {
                        x: 8
                        width: parent.width - 16
                        height: 52
                        radius: Theme.rMd
                        color: row.cur ? Theme.overlay : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                    }
                    Item {
                        x: 24
                        width: 32
                        height: 32
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle { visible: !!modelData.glyph; anchors.fill: parent; radius: 10; color: Theme.raised }
                        Icon { visible: !!modelData.glyph; anchors.centerIn: parent; name: modelData.glyph || ""; size: 18; color: Theme.accentText }
                        Image { visible: !modelData.glyph; anchors.fill: parent; sourceSize: Qt.size(64, 64); source: modelData.glyph ? "" : Quickshell.iconPath(modelData.icon || "", "application-x-executable") }
                    }
                    Column {
                        x: 72
                        width: parent.width - 150
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Txt { width: parent.width; variant: "body"; font.weight: Font.Medium; text: modelData.title }
                        Txt { width: parent.width; visible: text !== ""; variant: "caption"; text: modelData.sub; color: Theme.dim }
                    }
                    Rectangle {
                        visible: row.cur
                        anchors.right: parent.right
                        anchors.rightMargin: 28
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28
                        height: 22
                        radius: 6
                        color: Theme.raised
                        border.width: 1
                        border.color: Theme.border
                        Txt { anchors.centerIn: parent; variant: "caption"; text: "↵"; color: Theme.dim }
                    }
                    HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = row.index }
                    TapHandler { onTapped: win.run(row.modelData) }
                }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.border }
            Item {
                width: parent.width
                height: 44
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 24
                    spacing: 16
                    Repeater {
                        model: [["=", "calculate"], [">", "actions"], ["@", "windows"], ["#", "clipboard"]]
                        Row {
                            required property var modelData
                            spacing: 6
                            Rectangle { width: 20; height: 20; radius: 6; color: Theme.raised; border.width: 1; border.color: Theme.border
                                Txt { anchors.centerIn: parent; variant: "caption"; text: modelData[0]; color: Theme.dim } }
                            Txt { variant: "caption"; text: modelData[1]; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
                Txt { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; variant: "caption"; text: "esc to close"; color: Theme.faint }
            }
        }
    }
}
