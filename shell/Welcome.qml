import Quickshell
import QtQuick
import "palette.js" as P
// First-run "Welcome to Ralie": 5 screens (look, accent, dock, privacy, done).
FloatingWindow {
    id: win
    title: "Welcome to Ralie OS · Light as air"
    visible: true
    color: Theme.bg
    readonly property int freeW: Sys.screen ? Sys.screen.width - 64 : 1280
    readonly property int freeH: Sys.screen ? Sys.screen.height - Theme.barH - Theme.dockZone - 24 : 700
    implicitWidth: Math.max(720, Math.min(800, freeW))
    implicitHeight: Math.max(500, Math.min(560, freeH))
    minimumSize: Qt.size(implicitWidth, implicitHeight)
    maximumSize: Qt.size(implicitWidth, implicitHeight)
    property int step: 0
    readonly property var titles: ["Choose your look", "Pick an accent", "Place your dock", "Your privacy", "You're all set"]
    function finish() { Settings.firstRunDone = true }
    onVisibleChanged: if (!visible) finish()

    // ---- left rail
    Rectangle {
        id: rail
        width: 248
        height: parent.height
        color: Theme.surface
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.border }
        Image { x: 28; y: 32; width: 176; fillMode: Image.PreserveAspectFit; sourceSize.width: 400; source: "file:///usr/share/ralie/brand/ralie-lockup.png" }
        Column {
            x: 24
            y: 150
            spacing: 14
            Repeater {
                model: win.titles
                Row {
                    required property string modelData
                    required property int index
                    spacing: 12
                    Rectangle {
                        width: 24
                        height: 24
                        radius: 12
                        color: index < win.step ? Theme.accent : index === win.step ? Theme.overlay : "transparent"
                        border.width: index <= win.step ? 0 : 1
                        border.color: Theme.border
                        Behavior on color { ColorAnimation { duration: Motion.fast } }
                        Icon { visible: index < win.step; anchors.centerIn: parent; name: "check"; size: 14; color: Theme.onAccent }
                        Txt { visible: index >= win.step; anchors.centerIn: parent; variant: "caption"; font.weight: Font.DemiBold; text: index + 1; color: index === win.step ? Theme.text : Theme.faint }
                    }
                    Txt { anchors.verticalCenter: parent.verticalCenter; variant: "label"; text: modelData; color: index === win.step ? Theme.text : Theme.dim }
                }
            }
        }
    }

    // ---- page
    Item {
        x: rail.width + 40
        y: 40
        width: parent.width - rail.width - 80
        height: parent.height - 120
        Txt { id: head; variant: "display"; text: win.titles[win.step] }
        Txt {
            id: sub
            anchors.top: head.bottom
            anchors.topMargin: 6
            width: parent.width
            variant: "body"
            color: Theme.dim
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            text: ["Pick a theme. You can change it any time in Settings.", "Eight curated colors that work in light and dark.", "The dock never overlaps your windows.", "Ralie has no telemetry and no ads. Choose what you want on.", "Here's how to get around."][win.step]
        }
        // 0: theme previews
        Row {
            visible: win.step === 0
            y: 100
            spacing: 16
            Repeater {
                model: [{ v: "dark", t: "Dark" }, { v: "light", t: "Light" }, { v: "auto", t: "Auto" }]
                Column {
                    required property var modelData
                    spacing: 10
                    Rectangle {
                        readonly property var pal: P.palettes[modelData.v === "light" ? "light" : "dark"]
                        width: 148
                        height: 100
                        radius: Theme.rMd
                        color: pal.bg
                        border.width: Settings.theme === modelData.v ? 3 : 1
                        border.color: Settings.theme === modelData.v ? Theme.accent : Theme.border
                        Rectangle { x: 14; y: 14; width: 92; height: 56; radius: 8; color: parent.pal.surface; border.width: 1; border.color: parent.pal.border }
                        Rectangle { x: 22; y: 22; width: 40; height: 6; radius: 3; color: Theme.accent }
                        Rectangle { x: 22; y: 36; width: 60; height: 4; radius: 2; color: parent.pal.faint }
                        Rectangle { x: 28; y: 82; width: 92; height: 10; radius: 5; color: parent.pal.surface; border.width: 1; border.color: parent.pal.border }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Settings.theme = modelData.v }
                    }
                    Txt { width: 148; variant: "label"; text: modelData.t; horizontalAlignment: Text.AlignHCenter; color: Settings.theme === modelData.v ? Theme.text : Theme.dim }
                }
            }
        }
        // 1: accents
        Flow {
            visible: win.step === 1
            y: 100
            width: parent.width
            spacing: 14
            Repeater {
                model: Object.keys(P.accents)
                Rectangle {
                    required property string modelData
                    width: 64
                    height: 64
                    radius: 32
                    color: P.accents[modelData].hex
                    border.width: Settings.accent === modelData ? 4 : 0
                    border.color: Theme.text
                    scale: ah.hovered ? 1.08 : 1
                    Behavior on scale { Anim { easing.bezierCurve: Motion.spring } }
                    Icon { visible: Settings.accent === modelData; anchors.centerIn: parent; name: "check"; size: 24; color: P.accents[modelData].on }
                    HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Settings.accent = modelData }
                }
            }
        }
        // 2: dock position
        Row {
            visible: win.step === 2
            y: 100
            spacing: 16
            Repeater {
                model: [{ v: "bottom", t: "Bottom" }, { v: "left", t: "Left" }, { v: "right", t: "Right" }]
                Column {
                    required property var modelData
                    spacing: 10
                    Rectangle {
                        width: 148
                        height: 100
                        radius: Theme.rMd
                        color: Theme.surface
                        border.width: Settings.dock === modelData.v ? 3 : 1
                        border.color: Settings.dock === modelData.v ? Theme.accent : Theme.border
                        Rectangle { x: 10; y: 8; width: 128; height: 8; radius: 4; color: Theme.overlay }
                        Rectangle {
                            width: modelData.v === "bottom" ? 64 : 10
                            height: modelData.v === "bottom" ? 10 : 56
                            radius: 5
                            color: Theme.accent
                            x: modelData.v === "bottom" ? 42 : modelData.v === "left" ? 8 : 130
                            y: modelData.v === "bottom" ? 82 : 30
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Settings.dock = modelData.v }
                    }
                    Txt { width: 148; variant: "label"; text: modelData.t; horizontalAlignment: Text.AlignHCenter; color: Settings.dock === modelData.v ? Theme.text : Theme.dim }
                }
            }
        }
        // 3: privacy
        Card {
            visible: win.step === 3
            y: 100
            width: parent.width
            SetRow { label: "Privacy indicators"; sub: "A dot in the top bar when an app uses the mic, camera or screen"
                Toggle { checked: Settings.privacyIndicators; onToggled: v => Settings.privacyIndicators = v } }
            SetRow { label: "Lock after 5 minutes idle"; sep: false
                Toggle { checked: Settings.autoLock; onToggled: v => Settings.autoLock = v } }
        }
        // 4: done
        Card {
            visible: win.step === 4
            y: 100
            width: parent.width
            SetRow { label: "Super + Space"; sub: "Launcher: apps, calculator, unit converter, windows"; Rectangle { width: 1; height: 1; color: "transparent" } }
            SetRow { label: "Alt + Tab"; sub: "Switch windows with thumbnails" }
            SetRow { label: "Super + Tab"; sub: "Task view and workspaces" }
            SetRow { label: "Drag to an edge"; sub: "Snap a window to halves, quarters or maximize"; sep: false }
        }
    }

    // ---- footer
    Row {
        x: rail.width + 40
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        spacing: 6
        Repeater { model: 5; Rectangle { required property int index; width: index === win.step ? 22 : 8; height: 8; radius: 4; color: index === win.step ? Theme.accent : Theme.overlay; Behavior on width { Anim { easing.bezierCurve: Motion.spring } } } }
    }
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 40
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        spacing: 8
        Btn { visible: win.step > 0; text: "Back"; onClicked: win.step-- }
        Btn { primary: true; text: win.step < 4 ? "Continue" : "Get started"; onClicked: { if (win.step < 4) win.step++; else win.finish() } }
    }
}
