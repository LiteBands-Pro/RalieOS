pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import QtQuick
// Single owner of UI state, notifications, radios, focus modes and privacy detection.
Singleton {
    id: r
    // ---- UI state
    property string panel: ""            // "", "quick", "notifs", "net"
    property bool launcher: false
    property bool overview: false
    property bool layouts: false
    property bool settings: false
    property bool locked: false
    property bool switcher: false
    property int switchIdx: 1
    property string snapZone: ""
    property bool snapshotBoot: false
    property double lastClear: 0
    readonly property var screen: {
        var n = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "", s = Quickshell.screens
        for (var i = 0; i < s.length; i++) if (s[i].name === n) return s[i]
        return s[0]
    }
    function closeAll() { panel = ""; launcher = false; overview = false; layouts = false; switcher = false }
    function switchStep(d) { if (!switcher) { closeAll(); switchIdx = d > 0 ? 1 : -1; switcher = true } else switchIdx += d }
    function toggle(k) { var v = !r[k]; closeAll(); r[k] = v }
    function togglePanel(k) { if (Date.now() - lastClear < 250) return; var v = panel === k ? "" : k; closeAll(); panel = v; if (v) refresh() }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }      // only for constant strings; build untrusted input into argv via run()
    function run(argv) { Quickshell.execDetached(argv) }
    function sfx(n) { if (Settings.sounds) Quickshell.execDetached(["pw-play", "/usr/share/sounds/aether/stereo/" + n + ".wav"]) }
    function mins(s) { var p = s.split(":"); return parseInt(p[0]) * 60 + parseInt(p[1] || 0) }

    // ---- palette actions (launcher "> ..." items)
    function quick(k) {
        if (k === "wifi") toggleWifi(); else if (k === "bluetooth") toggleBt()
        else if (k === "dnd") Settings.dnd = !Settings.dnd
        else if (k === "dark") Settings.theme = Theme.dark ? "light" : "dark"
        else if (k === "motion") Settings.reduceMotion = !Settings.reduceMotion
        else if (k === "blur") Settings.blur = !Settings.blur
        else if (k === "lock") locked = true
        else if (k === "layouts") { closeAll(); layouts = true }
        else if (k === "settings") settings = true
        else if (k === "overview") { closeAll(); overview = true }
        else if (k === "gamemode") setFocus(Settings.focus === "gaming" ? "off" : "gaming")
        else setFocus(k)                    // work | gaming | quiet | off
    }

    // ---- focus modes
    function setFocus(m) { var wasGame = Settings.focus === "gaming"; Settings.focus = m;
        if (m === "gaming" || wasGame) run(["pkexec", "/usr/lib/aether/aether-gamemode", m === "gaming" ? "on" : "off"])   // CPU/GPU/PCIe tuning, reversible
        var pp = ({ off: "balanced", work: "balanced", gaming: "performance", quiet: "power-saver" }[m] || "balanced"); run(["powerprofilesctl", "set", pp]); profile = pp }
    function applyHypr() {
        var f = Settings.focus
        var c = ["keyword animations:enabled " + (Settings.reduceMotion || f === "gaming" ? 0 : 1),
                 "keyword decoration:blur:enabled " + (Settings.blur ? 1 : 0)]
        if (f === "gaming") c.push("keyword decoration:blur:enabled 0", "keyword misc:vfr 0", "keyword misc:vrr 2", "keyword general:gaps_in 0", "keyword general:gaps_out 0", "keyword decoration:rounding 0", "keyword decoration:shadow:enabled 0")
        else if (f === "work") c.push("keyword general:gaps_out 4")
        else if (f === "quiet") c.push("keyword general:gaps_out 24")
        run(["sh", "-c", 'aether-windows-conf "$1" "$2" "$3" >/dev/null; hyprctl reload >/dev/null; hyprctl --batch "$4" >/dev/null', "sh",
             Settings.tiling ? "tiling" : "floating", String(Settings.focusMode), String(Settings.titleButtons), c.join(" ; ")])
    }
    // Game mode: no idle-lock / sleep while it is on (the hardware tuning lives in /run and is gone after a reboot, so "gaming" is never restored at login)
    Process { command: ["systemd-inhibit", "--what=idle:sleep", "--who=Aether", "--why=Game mode", "--mode=block", "sleep", "infinity"]; running: Settings.loaded && Settings.focus === "gaming" }
    Connections {
        target: Settings
        function onReduceMotionChanged() { if (Settings.loaded) r.applyHypr() }
        function onBlurChanged() { if (Settings.loaded) r.applyHypr() }
        function onFocusChanged() { if (Settings.loaded) r.applyHypr() }
        function onTilingChanged() { if (Settings.loaded) r.applyHypr() }
        function onFocusModeChanged() { if (Settings.loaded) r.applyHypr() }
        function onTitleButtonsChanged() { if (Settings.loaded) r.applyHypr() }
        function onLoadedChanged() { if (Settings.loaded) { if (Settings.focus === "gaming") Settings.focus = "off"; r.applyHypr() } }
    }

    // ---- DND (manual || focus mode || schedule)
    SystemClock { id: clk; precision: SystemClock.Minutes }
    readonly property bool scheduleActive: {
        if (!Settings.dndSchedule) return false
        var m = clk.date.getHours() * 60 + clk.date.getMinutes(), f = mins(Settings.dndFrom), t = mins(Settings.dndTo)
        return f <= t ? (m >= f && m < t) : (m >= f || m < t)
    }
    readonly property bool dnd: Settings.dnd || Settings.focus !== "off" || scheduleActive

    // ---- notifications
    property var toasts: []
    function hide(n) { r.toasts = r.toasts.filter(x => x !== n) }
    function clearAll() {
        var v = srv.trackedNotifications.values, a = []
        for (var i = 0; i < v.length; i++) a.push(v[i])
        for (var j = 0; j < a.length; j++) a[j].dismiss()
    }
    readonly property int notifCount: srv.trackedNotifications.values.length
    readonly property var groups: {
        var v = srv.trackedNotifications.values, g = {}, o = []
        for (var i = v.length - 1; i >= 0; i--) { var k = v[i].appName || "System"; if (!g[k]) { g[k] = []; o.push(k) } g[k].push(v[i]) }
        return o.map(k => ({ app: k, items: g[k] }))
    }
    NotificationServer {
        id: srv
        keepOnReload: true; actionsSupported: true; bodyMarkupSupported: true
        onNotification: n => {
            n.tracked = true
            if (!r.dnd || n.urgency === NotificationUrgency.Critical) {
                r.toasts = r.toasts.concat([n]); r.sfx("notify"); n.closed.connect(() => r.hide(n))
            }
        }
    }

    // ---- audio / radios / brightness / power
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var tracked: {
        var o = [Pipewire.defaultAudioSink], n = Pipewire.nodes.values
        for (var i = 0; i < n.length; i++) o.push(n[i])
        return o
    }
    PwObjectTracker { objects: r.tracked }
    property bool wifi: false
    property int bright: 50
    property string profile: "balanced"
    property bool micMuted: false
    property bool camBlocked: false
    readonly property bool bt: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
    function toggleBt() { if (Bluetooth.defaultAdapter) Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled }
    function toggleWifi() { wifi = !wifi; run(["nmcli", "radio", "wifi", wifi ? "on" : "off"]) }
    function setProfile(p) { profile = p; run(["powerprofilesctl", "set", p]) }
    function setBright(p) { bright = p; bTimer.restart() }
    Timer { id: bTimer; interval: 120; onTriggered: r.run(["brightnessctl", "-q", "set", Math.round(r.bright) + "%"]) }
    function toggleMic() { micMuted = !micMuted; run(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", micMuted ? "1" : "0"]) }
    function toggleCam() { camBlocked = !camBlocked; run(["pkexec", "/usr/lib/aether/aether-camera", camBlocked ? "off" : "on"]) }
    function killScreen() { run(["systemctl", "--user", "restart", "xdg-desktop-portal-hyprland"]) }
    function refresh() { qWifi.running = true; qBr.running = true; qPp.running = true; qMic.running = true; qCam.running = true }
    Process { id: qWifi; command: ["nmcli", "radio", "wifi"]; stdout: StdioCollector { onStreamFinished: r.wifi = text.trim() === "enabled" } }
    Process { id: qBr; command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d %"]; stdout: StdioCollector { onStreamFinished: { var v = parseInt(text); if (!isNaN(v)) r.bright = v } } }
    Process { id: qPp; command: ["powerprofilesctl", "get"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) r.profile = text.trim() } }
    Process { id: qMic; command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | grep -q MUTED && echo 1 || echo 0"]; stdout: StdioCollector { onStreamFinished: r.micMuted = text.trim() === "1" } }
    Process { id: qCam; command: ["sh", "-c", "lsmod | grep -q '^uvcvideo' && echo 0 || echo 1"]; stdout: StdioCollector { onStreamFinished: r.camBlocked = text.trim() === "1" } }

    // ---- privacy: which apps hold mic / camera / screen-capture links right now (heuristic, verify in Phase 11)
    readonly property var privacy: {
        var out = [], lg = Pipewire.linkGroups.values
        for (var i = 0; i < lg.length; i++) {
            var t = lg[i].target
            if (!t || !t.properties) continue
            var mc = t.properties["media.class"], app = t.properties["application.name"] || t.name
            if (mc === "Stream/Input/Audio") out.push({ kind: "mic", app: app })
            else if (mc === "Stream/Input/Video") out.push({ kind: t.properties["media.role"] === "Screen" ? "screen" : "camera", app: app })
        }
        return out
    }

    // ---- snapshot boot banner (written by aether-snapshot-notice.service)
    FileView { path: "/run/aether-snapshot-boot"; printErrors: false; onLoaded: r.snapshotBoot = true }

    // ---- drag-snap preview zone, written by aether-snapd
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/aether/snapzone"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: r.snapZone = text().trim()
        onLoadFailed: r.snapZone = ""
    }
}
