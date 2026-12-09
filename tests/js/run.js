// Runs the greeter's pure-JS palette module under node (they are QML ".pragma library" files).
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert");
function load(file, extra) { const src = fs.readFileSync(file, "utf8").replace(/^\.pragma library/m, ""); const ctx = vm.createContext(extra || {}); vm.runInContext(src, ctx); return ctx; }
const P = load(process.argv[2] || "/tmp/g3/shell/palette.js");
let n = 0; const t = (name, fn) => { fn(); n++; console.log("ok  ", name); };
// palette helpers (greeter)
t("palette: 8 accents, 2 palettes", () => { assert.strictEqual(Object.keys(P.accents).length, 8); assert.ok(P.palettes.dark && P.palettes.light); });
t("accentText: dark mode unchanged", () => assert.strictEqual(P.accentText("#6FBEE9", true), "#6FBEE9"));
const lum = h => { const c = [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16) / 255).map(v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)); return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; };
t("accentText: light mode >= 4.5:1 on white for every accent", () => { for (const k of Object.keys(P.accents)) { const h = P.accentText(P.accents[k].hex, false); assert.ok(1.05 / (lum(h) + 0.05) >= 4.5, k + " " + h); } });
t("nearestAccent", () => assert.strictEqual(P.nearestAccent(111, 190, 233), "blue"));
console.log("\n" + n + " JS tests passed");
