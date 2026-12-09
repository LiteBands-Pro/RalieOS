pragma Singleton
import Quickshell
import QtQuick
import "palette.js" as P
// Design tokens for the whole shell. Flat solid colors only; depth comes from hairlines and Elev shadows.
Singleton {
    readonly property bool dark: Settings.theme === "dark" || (Settings.theme === "auto" && (clk.date.getHours() < 7 || clk.date.getHours() >= 19))
    readonly property var p: P.palettes[dark ? "dark" : "light"]
    readonly property var a: Settings.accent === "custom" ? ({ hex: Settings.accentHex, on: P.on(Settings.accentHex) }) : (P.accents[Settings.accent] || P.accents.blue)
    // surfaces: bg < surface < raised < overlay
    readonly property color bg: p.bg
    readonly property color surface: p.surface
    readonly property color raised: p.raised
    readonly property color overlay: p.overlay
    readonly property color border: p.border
    readonly property color text: p.text
    readonly property color dim: p.dim
    readonly property color faint: p.faint
    readonly property color danger: p.danger
    readonly property color ok: p.ok
    readonly property color warn: p.warn
    readonly property color accent: a.hex
    readonly property color onAccent: a.on
    readonly property color accentText: P.accentText(a.hex, dark)   // accent used as text/icon on surfaces (contrast-safe)
    readonly property color thumb: dark ? p.overlay : p.surface
    // interaction overlays (applied on top of any fill)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.05)
    readonly property color press: dark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color scrim: Qt.rgba(0.04, 0.05, 0.1, dark ? 0.62 : 0.38)
    readonly property color onPhoto: "#FFFFFF"                  // text drawn over wallpaper photos (lock/greeter)
    readonly property color onPhotoDim: Qt.rgba(1, 1, 1, 0.74)
    readonly property color glass: Qt.rgba(1, 1, 1, 0.14)       // flat translucent fill over photos
    readonly property color glassLine: Qt.rgba(1, 1, 1, 0.26)
    // type
    readonly property string font: "Inter"
    readonly property int fsCaption: P.tokens.type.caption
    readonly property int fsLabel: P.tokens.type.label
    readonly property int fsBody: P.tokens.type.body
    readonly property int fsTitle: P.tokens.type.title
    readonly property int fsHeading: P.tokens.type.heading
    readonly property int fsDisplay: P.tokens.type.display
    readonly property int fsClock: P.tokens.type.clock
    // spacing scale (4 / 8 / 12 / 16 / 24 / 32 / 48)
    readonly property int sp1: P.tokens.space[0]
    readonly property int sp2: P.tokens.space[1]
    readonly property int sp3: P.tokens.space[2]
    readonly property int sp4: P.tokens.space[3]
    readonly property int sp5: P.tokens.space[4]
    readonly property int sp6: P.tokens.space[5]
    readonly property int sp7: P.tokens.space[6]
    // radii
    readonly property int rXs: P.tokens.radius.xs
    readonly property int rSm: P.tokens.radius.sm
    readonly property int rMd: P.tokens.radius.md
    readonly property int rLg: P.tokens.radius.lg
    readonly property int rXl: P.tokens.radius.xl
    // layout
    readonly property int barH: 48        // bar window height (8 gap + 32 island + 8 gap)
    readonly property int dockZone: 84    // space the dock reserves (64 tile bar + 20 margin)
    SystemClock { id: clk; precision: SystemClock.Minutes }
}
