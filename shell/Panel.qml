import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
// Control panel: Quick settings / Notifications / Network (Wi-Fi + Bluetooth).
PanelWindow {
    id: win
    screen: Sys.screen
    anchors {
        top: true
        right: true
        bottom: true
    }
    implicitWidth: 408
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "aether-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region { item: card }
    property bool shown: false
    property var nets: []
    property string pwFor: ""
    Component.onCompleted: { shown = true; scan.running = true }
    HyprlandFocusGrab { windows: [win]; active: true; onCleared: { Sys.panel = ""; Sys.lastClear = Date.now() } }
    Connections { target: Sys; function onPanelChanged() { if (Sys.panel === "net") scan.running = true } }

    Process {
        id: scan
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                var o = [], seen = {}
                text.trim().split("\n").forEach(l => {
                    var f = l.replace(/\\:/g, "\u0001").split(":")
                    if (f.length < 4 || !f[1]) return
                    var ssid = f[1].replace(/\u0001/g, ":")
                    if (seen[ssid]) return
                    seen[ssid] = 1
                    o.push({ ssid: ssid, signal: parseInt(f[2]), sec: f[3] !== "", use: f[0] === "*" })
                })
                o.sort((a, b) => b.signal - a.signal)
                win.nets = o
            }
        }
    }
    Process {
        id: conn
        property bool sec: false
        property string ssid: ""
        property string pending: ""     // password lives only in memory and is fed via stdin: never in argv (visible in /proc/*/cmdline)
        stdinEnabled: true
        onStarted: { if (pending !== "") write(pending + "\n"); pending = "" }
        onExited: code => { pending = ""; if (code !== 0 && sec) win.pwFor = ssid; else { win.pwFor = ""; scan.running = true } }
    }
    function connect(ssid, sec, pw) {
        conn.ssid = ssid
        conn.sec = sec
        conn.pending = pw || ""
        conn.command = pw ? ["nmcli", "--ask", "dev", "wifi", "connect", ssid] : ["nmcli", "dev", "wifi", "connect", ssid]
        conn.running = true
    }
    readonly property int vol: Sys.sink && Sys.sink.audio ? Math.round(Sys.sink.audio.volume * 100) : 0

    Elev { anchors.fill: card; radius: card.radius; level: 2; spread: 10 }   // window margins are 8 top, 16 sides/bottom: the shadow must fit inside
    Rectangle {
        id: card
        x: win.shown ? 16 : 40
        y: 8
        width: 376
        height: parent.height - 24
        radius: Theme.rXl
        color: Theme.surface
        border.width: 1
        border.color: Theme.border
        opacity: win.shown ? 1 : 0
        Behavior on opacity { Anim {} }
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
        Seg {
            id: tabs
            x: 16
            y: 16
            width: parent.width - 32
            fill: true
            options: [{ v: "quick", t: "Quick" }, { v: "notifs", t: "Alerts" }, { v: "net", t: "Network" }]
            value: Sys.panel
            onPick: v => Sys.panel = v
        }

        // ---------- Quick settings
        Flickable {
            id: qflick
            visible: Sys.panel === "quick"
            x: 16
            y: 72
            width: parent.width - 32
            height: parent.height - 88
            contentHeight: qcol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: qcol
                width: parent.width
                spacing: 16
                Grid {
                    columns: 2
                    spacing: 8
                    QsTile { label: "Wi-Fi"; detail: Sys.wifi ? "On" : "Off"; icon: "wifi"; on: Sys.wifi; onClicked: Sys.toggleWifi() }
                    QsTile { label: "Bluetooth"; detail: Sys.bt ? "On" : "Off"; icon: "bluetooth"; on: Sys.bt; onClicked: Sys.toggleBt() }
                    QsTile { label: "Do not disturb"; detail: Sys.dnd ? "On" : "Off"; icon: "moon"; on: Sys.dnd; onClicked: Settings.dnd = !Settings.dnd }
                    QsTile { label: "Appearance"; detail: Theme.dark ? "Dark" : "Light"; icon: "sun"; on: false; onClicked: Settings.theme = Theme.dark ? "light" : "dark" }
                    QsTile { label: "Microphone"; detail: Sys.micMuted ? "Muted" : "Live"; icon: "mic"; on: !Sys.micMuted; onClicked: Sys.toggleMic() }
                    QsTile { label: "Camera"; detail: Sys.camBlocked ? "Blocked" : "Available"; icon: "camera"; on: !Sys.camBlocked; onClicked: Sys.toggleCam() }
                    QsTile { label: "Reduce motion"; detail: Settings.reduceMotion ? "On" : "Off"; icon: "history"; on: Settings.reduceMotion; onClicked: Settings.reduceMotion = !Settings.reduceMotion }
                    QsTile { label: "Window blur"; detail: Settings.blur ? "On" : "Off"; icon: "layout"; on: Settings.blur; onClicked: Settings.blur = !Settings.blur }
                }
                Rectangle {
                    width: parent.width
                    height: 124
                    radius: Theme.rLg - 2
                    color: Theme.raised
                    border.width: 1
                    border.color: Theme.border
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 14
                        Row {
                            width: parent.width
                            spacing: 12
                            BarBtn { icon: Sys.sink && Sys.sink.audio && Sys.sink.audio.muted ? "volume-mute" : "volume"; onClicked: if (Sys.sink && Sys.sink.audio) Sys.sink.audio.muted = !Sys.sink.audio.muted }
                            Slide { width: parent.width - 28 - 12 - 44 - 12; anchors.verticalCenter: parent.verticalCenter; value: Sys.sink && Sys.sink.audio ? Sys.sink.audio.volume : 0; onMoved: v => { if (Sys.sink && Sys.sink.audio) Sys.sink.audio.volume = v } }
                            Txt { width: 44; variant: "caption"; text: win.vol + "%"; color: Theme.dim; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                        }
                        Row {
                            width: parent.width
                            spacing: 12
                            BarBtn { icon: "sun" }
                            Slide { width: parent.width - 28 - 12 - 44 - 12; anchors.verticalCenter: parent.verticalCenter; value: Sys.bright / 100; onMoved: v => Sys.setBright(Math.max(1, Math.round(v * 100))) }
                            Txt { width: 44; variant: "caption"; text: Sys.bright + "%"; color: Theme.dim; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
                Column {
                    width: parent.width
                    spacing: 8
                    Txt { variant: "caption"; text: "POWER"; color: Theme.faint; font.letterSpacing: 1 }
                    Seg { width: parent.width; fill: true; options: [{ v: "power-saver", t: "Saver" }, { v: "balanced", t: "Balanced" }, { v: "performance", t: "Perf" }]; value: Sys.profile; onPick: v => Sys.setProfile(v) }
                }
                Column {
                    width: parent.width
                    spacing: 8
                    Txt { variant: "caption"; text: "FOCUS"; color: Theme.faint; font.letterSpacing: 1 }
                    Seg { width: parent.width; fill: true; options: [{ v: "off", t: "Off" }, { v: "work", t: "Work" }, { v: "gaming", t: "Game" }, { v: "quiet", t: "Quiet" }]; value: Settings.focus; onPick: v => Sys.setFocus(v) }
                }
                Row {
                    width: parent.width
                    spacing: 8
                    Btn { width: (parent.width - 24) / 4; icon: "layout"; onClicked: { Sys.closeAll(); Sys.layouts = true } }
                    Btn { width: (parent.width - 24) / 4; icon: "sliders"; onClicked: { Sys.closeAll(); Sys.settings = true } }
                    Btn { width: (parent.width - 24) / 4; icon: "lock"; onClicked: { Sys.closeAll(); Sys.locked = true } }
                    Btn { width: (parent.width - 24) / 4; icon: "power"; onClicked: Sys.run(["systemctl", "poweroff"]) }
                }
            }
        }

        Item {   // bottom fade: tells the person the quick list scrolls
            visible: Sys.panel === "quick" && qflick.contentHeight > qflick.height + 4 && !qflick.atYEnd
            x: 16; y: parent.height - 16 - 36; width: parent.width - 32; height: 36
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    y: index * 6; width: parent.width; height: 6
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, (index + 1) / 6)
                }
            }
        }

        // ---------- Notifications
        Item {
            visible: Sys.panel === "notifs"
            x: 16
            y: 72
            width: parent.width - 32
            height: parent.height - 88
            Row {
                id: nHead
                width: parent.width
                spacing: 8
                Txt { variant: "heading"; text: "Notifications"; width: parent.width - 8 - dndBtn.width - 8 - clearBtn.width; anchors.verticalCenter: parent.verticalCenter }
                Btn { id: dndBtn; height: 34; icon: "moon"; active: Settings.dnd; onClicked: Settings.dnd = !Settings.dnd }
                Btn { id: clearBtn; height: 34; text: "Clear"; onClicked: Sys.clearAll() }
            }
            Flickable {
                y: 50
                width: parent.width
                height: parent.height - 50
                contentHeight: nCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: nCol
                    width: parent.width
                    spacing: 8
                    Column {
                        visible: Sys.notifCount === 0
                        width: parent.width
                        topPadding: 80
                        spacing: 10
                        Icon { name: "bell-off"; size: 32; color: Theme.faint; anchors.horizontalCenter: parent.horizontalCenter }
                        Txt { width: parent.width; variant: "body"; text: "You're all caught up"; color: Theme.dim; horizontalAlignment: Text.AlignHCenter }
                    }
                    Repeater {
                        model: Sys.groups
                        Column {
                            required property var modelData
                            width: nCol.width
                            spacing: 8
                            Txt { variant: "caption"; text: modelData.app.toUpperCase() + "  ·  " + modelData.items.length; color: Theme.faint; font.letterSpacing: 1; topPadding: 4 }
                            Repeater { model: modelData.items; NotifCard { required property var modelData; n: modelData; width: nCol.width } }
                        }
                    }
                }
            }
        }

        // ---------- Network + Bluetooth
        Flickable {
            visible: Sys.panel === "net"
            x: 16
            y: 72
            width: parent.width - 32
            height: parent.height - 88
            contentHeight: netCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: netCol
                width: parent.width
                spacing: 6
                Row {
                    width: parent.width
                    Txt { variant: "heading"; text: "Wi-Fi"; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter }
                    BarBtn { icon: "history"; onClicked: scan.running = true }
                }
                Repeater {
                    model: win.nets
                    Rectangle {
                        required property var modelData
                        width: netCol.width
                        height: 48
                        radius: Theme.rMd
                        color: modelData.use ? Theme.overlay : nhov.hovered ? Theme.hover : "transparent"
                        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "wifi"; size: 18; color: modelData.use ? Theme.accentText : Theme.text; opacity: 0.4 + 0.6 * Math.min(1, modelData.signal / 80) }
                        Txt { x: 46; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; text: modelData.ssid; font.weight: modelData.use ? Font.DemiBold : Font.Normal }
                        Icon { visible: modelData.sec; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; name: "lock"; size: 16; color: Theme.dim }
                        HoverHandler { id: nhov; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: win.connect(modelData.ssid, modelData.sec, "") }
                    }
                }
                Row {
                    visible: win.pwFor !== ""
                    width: parent.width
                    spacing: 8
                    Rectangle {
                        width: parent.width - 100
                        height: 40
                        radius: Theme.rMd
                        color: Theme.raised
                        border.width: 1
                        border.color: pw.activeFocus ? Theme.accentText : Theme.border
                        TextInput {
                            id: pw
                            anchors.fill: parent
                            anchors.margins: 12
                            echoMode: TextInput.Password
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: 14
                            onAccepted: { win.connect(win.pwFor, true, text); text = "" }
                            Txt { visible: !pw.text; text: "Password for " + win.pwFor; color: Theme.faint; width: parent.width }
                        }
                    }
                    Btn { primary: true; text: "Join"; onClicked: { win.connect(win.pwFor, true, pw.text); pw.text = "" } }
                }
                Txt { variant: "heading"; text: "Bluetooth"; topPadding: 16 }
                Repeater {
                    model: Bluetooth.devices
                    Rectangle {
                        required property var modelData
                        visible: modelData.paired || modelData.connected || (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering)
                        width: netCol.width
                        height: visible ? 48 : 0
                        radius: Theme.rMd
                        color: modelData.connected ? Theme.overlay : bhov.hovered ? Theme.hover : "transparent"
                        Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "bluetooth"; size: 18; color: modelData.connected ? Theme.accentText : Theme.text }
                        Txt { x: 46; width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter; text: modelData.name }
                        Txt { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; variant: "caption"; color: Theme.dim; text: modelData.connected ? "Connected" : modelData.paired ? "Paired" : "" }
                        HoverHandler { id: bhov; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: modelData.connected ? modelData.disconnect() : (modelData.paired ? modelData.connect() : modelData.pair()) }
                    }
                }
                Btn { text: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering ? "Stop scanning" : "Scan for devices"; icon: "search"; onClicked: { var a = Bluetooth.defaultAdapter; if (a) a.discovering = !a.discovering } }
            }
        }
    }
}
