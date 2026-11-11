pragma Singleton
import Quickshell
import QtQuick
import "palette.js" as P
// Design tokens exposed to QML; all colors are solid.
Singleton {
    readonly property bool dark: Settings.theme === "dark" || (Settings.theme === "auto" && (clk.date.getHours() < 7 || clk.date.getHours() >= 19))
    readonly property var p: P.palettes[dark ? "dark" : "light"]
    readonly property var a: Settings.accent === "custom" ? ({ hex: Settings.accentHex, on: P.on(Settings.accentHex) }) : (P.accents[Settings.accent] || P.accents.blue)
    readonly property color bg: p.bg
    readonly property color surface: p.surface
    readonly property color raised: p.raised
    readonly property color border: p.border
    readonly property color text: p.text
    readonly property color dim: p.dim
    readonly property color danger: p.danger
    readonly property color ok: p.ok
    readonly property color warn: p.warn
    readonly property color accent: a.hex
    readonly property color onAccent: a.on
    readonly property string font: "Inter"
    readonly property int rSm: P.tokens.radius.sm
    readonly property int rMd: P.tokens.radius.md
    readonly property int rLg: P.tokens.radius.lg
    SystemClock { id: clk; precision: SystemClock.Minutes }
}
