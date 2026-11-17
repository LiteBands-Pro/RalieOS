.pragma library
// Launcher brain: fuzzy match, calculator, unit converter, quick actions, window switcher.
var HIDDEN = /^(About Xfce|Avahi .*(Browser)|Advanced Network Configuration|Qt V4L2.*|Qt V4L2 video capture.*)$/
function fuzzy(q, s) {
    q = q.toLowerCase(); s = s.toLowerCase()
    var qi = 0, sc = 0, last = -2
    for (var i = 0; i < s.length && qi < q.length; i++)
        if (s[i] === q[qi]) { sc += 1 + (i === last + 1 ? 3 : 0) + (i === 0 || " -_.".indexOf(s[i - 1]) >= 0 ? 5 : 0); last = i; qi++ }
    return qi === q.length ? sc - s.length * 0.05 : -1
}
function calc(src) {
    var t = src.replace(/\s+/g, "").toLowerCase(), p = 0
    var F = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, abs: Math.abs }
    function num() {
        var m = /^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?/.exec(t.slice(p))
        if (m) { p += m[0].length; return parseFloat(m[0]) }
        m = /^[a-z]+/.exec(t.slice(p)); if (!m) throw 0
        p += m[0].length
        if (m[0] === "pi") return Math.PI
        if (m[0] === "e") return Math.E
        if (!F[m[0]] || t[p] !== "(") throw 0
        p++; var v = expr(); if (t[p++] !== ")") throw 0
        return F[m[0]](v)
    }
    function atom() {
        if (t[p] === "-") { p++; return -atom() }
        if (t[p] === "+") { p++; return atom() }
        if (t[p] === "(") { p++; var v = expr(); if (t[p++] !== ")") throw 0; return v }
        return num()
    }
    function pow() { var b = atom(); if (t[p] === "^") { p++; return Math.pow(b, pow()) } return b }
    function term() { var v = pow(); while (p < t.length && "*/%".indexOf(t[p]) >= 0) { var o = t[p++], r = pow(); v = o === "*" ? v * r : o === "/" ? v / r : v % r } return v }
    function expr() { var v = term(); while (t[p] === "+" || t[p] === "-") { var o = t[p++], r = term(); v = o === "+" ? v + r : v - r } return v }
    try { var v = expr(); return p === t.length && isFinite(v) ? v : null } catch (e) { return null }
}
function fmt(n) { return parseFloat(n.toPrecision(8)).toString() }
var U = {
    length: { mm: .001, cm: .01, m: 1, km: 1000, "in": .0254, ft: .3048, yd: .9144, mi: 1609.344 },
    mass: { mg: 1e-6, g: .001, kg: 1, oz: .028349523, lb: .45359237 },
    data: { b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824 },
    time: { s: 1, min: 60, h: 3600, d: 86400 },
    speed: { ms: 1, kmh: .277778, mph: .44704, kn: .514444 }
}
function convert(q) {
    var m = /^([\d.]+)\s*([a-z]+)\s+(?:to|in)\s+([a-z]+)$/.exec(q.trim().toLowerCase())
    if (!m) return null
    var v = parseFloat(m[1]), a = m[2], b = m[3]
    if ("cfk".indexOf(a) >= 0 && "cfk".indexOf(b) >= 0 && a.length === 1 && b.length === 1) {
        var c = a === "c" ? v : a === "f" ? (v - 32) * 5 / 9 : v - 273.15
        return fmt(b === "c" ? c : b === "f" ? c * 9 / 5 + 32 : c + 273.15) + (b === "k" ? " K" : " °" + b.toUpperCase())
    }
    for (var k in U) if (U[k][a] && U[k][b]) return fmt(v * U[k][a] / U[k][b]) + " " + b
    return null
}
var ACTIONS = [["Wi-Fi", "wifi"], ["Bluetooth", "bluetooth"], ["Do Not Disturb", "dnd"], ["Toggle dark mode", "dark"],
    ["Reduce motion", "motion"], ["Blur", "blur"], ["Lock screen", "lock"], ["Focus: Work", "work"], ["Focus: Gaming", "gaming"],
    ["Focus: Quiet", "quiet"], ["Focus: Off", "off"], ["Layouts", "layouts"], ["Settings", "settings"], ["Overview", "overview"]]
function top(list, n) { list.sort(function (a, b) { return b.s - a.s }); return list.slice(0, n) }
function query(q, apps, wins, clip) {
    q = q.trim()
    var out = [], i
    if (q[0] === ">") {
        var s = q.slice(1).trim()
        for (i = 0; i < ACTIONS.length; i++) { var sc = s ? fuzzy(s, ACTIONS[i][0]) : 0; if (sc >= 0) out.push({ s: sc, kind: "qs", title: ACTIONS[i][0], sub: "Quick action", glyph: "sliders", key: ACTIONS[i][1] }) }
        return top(out, 8)
    }
    if (q[0] === "@") {
        var w = q.slice(1).trim()
        for (i = 0; i < wins.length; i++) { var s2 = w ? fuzzy(w, wins[i].title + " " + wins[i].appId) : 0; if (s2 >= 0) out.push({ s: s2, kind: "win", title: wins[i].title, sub: wins[i].appId, icon: wins[i].appId, ref: wins[i] }) }
        return top(out, 8)
    }
    if (q[0] === "#") {
        var c = q.slice(1).trim()
        for (i = 0; i < clip.length; i++) { var t = clip[i].split("\t"); if (t.length < 2) continue; var s3 = c ? fuzzy(c, t[1]) : 1; if (s3 >= 0) out.push({ s: -i, kind: "clip", title: t[1], sub: "Clipboard", glyph: "check", ref: t[0] }) }
        return top(out, 8)
    }
    var head = []
    if (q[0] === "=" || (/^[\d(.]/.test(q) && /[+\-*\/^%]/.test(q))) {
        var v = calc(q[0] === "=" ? q.slice(1) : q)
        if (v !== null) head.push({ kind: "calc", title: "= " + fmt(v), sub: "Enter to copy", glyph: "check", ref: fmt(v) })
    }
    var cv = convert(q)
    if (cv) head.push({ kind: "calc", title: cv, sub: "Enter to copy", glyph: "check", ref: cv.split(" ")[0] })
    for (i = 0; i < apps.length; i++) {
        var a = apps[i]; if (a.noDisplay || HIDDEN.test(a.name)) continue
        var sa = q ? Math.max(fuzzy(q, a.name), (a.genericName ? fuzzy(q, a.genericName) - 3 : -1)) : 0
        if (sa >= 0) out.push({ s: q ? sa : -i, kind: "app", title: a.name, sub: a.comment || a.genericName || "", icon: a.icon, ref: a })
    }
    if (!q) out.sort(function (x, y) { return x.title.localeCompare(y.title) }); else out = top(out, 8)
    return head.concat(out).slice(0, 8)
}
