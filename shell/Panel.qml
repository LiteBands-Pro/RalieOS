import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick
// Right-hand control panel: Quick settings / Notifications / Network (Wi-Fi + Bluetooth).
PanelWindow {
    id: win
    screen: Sys.screen
    anchors { top: true; right: true; bottom: true }
    margins { top: 8; right: 8; bottom: 8 }
    implicitWidth: 376
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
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
                    seen[ssid] = 1; o.push({ ssid: ssid, signal: parseInt(f[2]), sec: f[3] !== "", use: f[0] === "*" })
                })
                o.sort((a, b) => b.signal - a.signal); win.nets = o
            }
        }
    }
    Process {
        id: conn
        property bool sec: false
        property string ssid: ""
        onExited: code => { if (code !== 0 && sec) win.pwFor = ssid; else { win.pwFor = ""; scan.running = true } }
    }
    function connect(ssid, sec, pw) {
        conn.ssid = ssid; conn.sec = sec
        conn.command = pw ? ["nmcli", "dev", "wifi", "connect", ssid, "password", pw] : ["nmcli", "dev", "wifi", "connect", ssid]
        conn.running = true
    }

    Rectangle {
        id: card
        x: win.shown ? 0 : 24; width: parent.width; height: parent.height
        radius: Theme.rLg; color: Theme.surface; border.width: 1; border.color: Theme.border
        opacity: win.shown ? 1 : 0
        Behavior on opacity { Anim {} }
        Behavior on x { Anim { easing.bezierCurve: Motion.spring } }
        Column {
            x: 16; y: 16; width: parent.width - 32; spacing: 16
            Seg { options: [{ v: "quick", t: "Quick" }, { v: "notifs", t: "Alerts" }, { v: "net", t: "Network" }]; value: Sys.panel; onPick: v => Sys.panel = v }

            // ---------- Quick settings
            Column {
                visible: Sys.panel === "quick"; width: parent.width; spacing: 16
                Grid {
                    columns: 2; spacing: 8
                    Repeater {
                        model: [
                            { t: "Wi-Fi", i: "wifi", on: Sys.wifi, f: () => Sys.toggleWifi() },
                            { t: "Bluetooth", i: "bluetooth", on: Sys.bt, f: () => Sys.toggleBt() },
                            { t: "Do not disturb", i: "moon", on: Sys.dnd, f: () => Settings.dnd = !Settings.dnd },
                            { t: Theme.dark ? "Dark" : "Light", i: "sun", on: false, f: () => Settings.theme = Theme.dark ? "light" : "dark" },
                            { t: "Mic muted", i: "mic", on: Sys.micMuted, f: () => Sys.toggleMic() },
                            { t: "Camera off", i: "camera", on: Sys.camBlocked, f: () => Sys.toggleCam() },
                            { t: "Reduce motion", i: "history", on: Settings.reduceMotion, f: () => Settings.reduceMotion = !Settings.reduceMotion },
                            { t: "Blur", i: "layout", on: Settings.blur, f: () => Settings.blur = !Settings.blur }
                        ]
                        Btn { required property var modelData; width: 164; text: modelData.t; icon: modelData.i; active: modelData.on; onClicked: modelData.f() }
                    }
                }
                Row { spacing: 12
                    Icon { name: Sys.sink && Sys.sink.audio && Sys.sink.audio.muted ? "volume-mute" : "volume"; anchors.verticalCenter: parent.verticalCenter
                        MouseArea { anchors.fill: parent; onClicked: if (Sys.sink) Sys.sink.audio.muted = !Sys.sink.audio.muted } }
                    Slide { width: 300; value: Sys.sink && Sys.sink.audio ? Sys.sink.audio.volume : 0; onMoved: v => { if (Sys.sink && Sys.sink.audio) Sys.sink.audio.volume = v } } }
                Row { spacing: 12
                    Icon { name: "sun"; anchors.verticalCenter: parent.verticalCenter }
                    Slide { width: 300; value: Sys.bright / 100; onMoved: v => Sys.setBright(Math.max(1, Math.round(v * 100))) } }
                Seg { options: [{ v: "power-saver", t: "Saver" }, { v: "balanced", t: "Balanced" }, { v: "performance", t: "Perf" }]; value: Sys.profile; onPick: v => Sys.setProfile(v) }
                Seg { options: [{ v: "off", t: "Off" }, { v: "work", t: "Work" }, { v: "gaming", t: "Game" }, { v: "quiet", t: "Quiet" }]; value: Settings.focus; onPick: v => Sys.setFocus(v) }
                Row { spacing: 8
                    Btn { icon: "layout"; onClicked: { Sys.closeAll(); Sys.layouts = true } }
                    Btn { icon: "sliders"; onClicked: { Sys.closeAll(); Sys.settings = true } }
                    Btn { icon: "lock"; onClicked: { Sys.closeAll(); Sys.locked = true } }
                    Btn { icon: "power"; onClicked: Sys.sh("systemctl poweroff") } }
            }

            // ---------- Notifications
            Column {
                visible: Sys.panel === "notifs"; width: parent.width; spacing: 12
                Row { spacing: 8
                    Btn { icon: "moon"; text: "Do not disturb"; active: Settings.dnd; onClicked: Settings.dnd = !Settings.dnd }
                    Btn { icon: "x"; text: "Clear all"; onClicked: Sys.clearAll() } }
                Flickable {
                    width: parent.width; height: card.height - 160; contentHeight: nCol.implicitHeight; clip: true
                    Column {
                        id: nCol; width: parent.width; spacing: 8
                        Txt { visible: Sys.notifCount === 0; text: "No notifications"; color: Theme.dim }
                        Repeater {
                            model: Sys.groups
                            Column {
                                required property var modelData
                                width: nCol.width; spacing: 8
                                Txt { text: modelData.app + " · " + modelData.items.length; color: Theme.dim; font.pixelSize: 12 }
                                Repeater { model: modelData.items; NotifCard { required property var modelData; n: modelData; width: nCol.width } }
                            }
                        }
                    }
                }
            }

            // ---------- Network + Bluetooth
            Flickable {
                visible: Sys.panel === "net"; width: parent.width; height: card.height - 100; contentHeight: netCol.implicitHeight; clip: true
                Column {
                    id: netCol; width: parent.width; spacing: 8
                    Row { spacing: 8
                        Txt { text: "Wi-Fi"; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        Btn { height: 32; icon: "history"; onClicked: scan.running = true } }
                    Repeater {
                        model: win.nets
                        Btn { required property var modelData; width: netCol.width; height: 36; icon: modelData.sec ? "lock" : "wifi"; text: modelData.ssid; active: modelData.use
                            onClicked: win.connect(modelData.ssid, modelData.sec, "") }
                    }
                    Row { visible: win.pwFor !== ""; spacing: 8
                        Rectangle { width: 220; height: 40; radius: Theme.rMd; color: Theme.raised
                            TextInput { id: pw; anchors.fill: parent; anchors.margins: 12; echoMode: TextInput.Password; color: Theme.text; font.family: Theme.font; font.pixelSize: 14
                                onAccepted: { win.connect(win.pwFor, true, text); text = "" } } }
                        Btn { text: "Connect " + win.pwFor; onClicked: { win.connect(win.pwFor, true, pw.text); pw.text = "" } } }
                    Txt { text: "Bluetooth"; color: Theme.dim; topPadding: 8 }
                    Repeater {
                        model: Bluetooth.devices
                        Btn { required property var modelData; visible: modelData.paired || modelData.connected || (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering)
                            width: netCol.width; height: 36; icon: "bluetooth"; text: modelData.name; active: modelData.connected
                            onClicked: modelData.connected ? modelData.disconnect() : (modelData.paired ? modelData.connect() : modelData.pair()) }
                    }
                    Btn { text: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering ? "Stop scan" : "Scan for devices"; onClicked: { var a = Bluetooth.defaultAdapter; if (a) a.discovering = !a.discovering } }
                }
            }
        }
    }
}
