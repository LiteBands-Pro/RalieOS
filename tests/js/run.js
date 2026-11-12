// Runs the shell's pure-JS modules under node (they are QML ".pragma library" files).
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert");
function load(file, extra) { const src = fs.readFileSync(file, "utf8").replace(/^\.pragma library/m, ""); const ctx = vm.createContext(extra || {}); vm.runInContext(src, ctx); return ctx; }
const S = load(path.join(__dirname, "../../shell/Search.js"));
const P = load(process.argv[2] || "/tmp/g3/shell/palette.js");
let n = 0; const t = (name, fn) => { fn(); n++; console.log("ok  ", name); };
t("calc basic", () => assert.strictEqual(S.calc("2*(3+4)"), 14));
t("calc pow/precedence", () => assert.strictEqual(S.calc("2+3^2*2"), 20));
t("calc functions", () => assert.ok(Math.abs(S.calc("sqrt(16)+abs(-2)") - 6) < 1e-9));
t("calc rejects junk", () => { assert.strictEqual(S.calc("2+"), null); assert.strictEqual(S.calc("alert(1)"), null); assert.strictEqual(S.calc("1/0"), null); });
t("convert km->mi", () => assert.strictEqual(S.convert("5 km to mi"), "3.106856 mi"));
t("convert C->F", () => assert.strictEqual(S.convert("100 c to f"), "212 °F"));
t("convert data", () => assert.strictEqual(S.convert("2 gb to mb"), "2000 mb"));
t("convert unknown units", () => assert.strictEqual(S.convert("5 foo to bar"), null));
t("fuzzy ranks word starts", () => assert.ok(S.fuzzy("ff", "Firefox") > S.fuzzy("ff", "Buffer overflow")));
t("fuzzy no match", () => assert.strictEqual(S.fuzzy("zz", "Firefox"), -1));
const apps = [{ name: "Firefox", icon: "firefox", comment: "Browser", genericName: "Web Browser", noDisplay: false }, { name: "Foot", icon: "foot", comment: "", genericName: "Terminal", noDisplay: false }, { name: "Hidden", icon: "x", noDisplay: true }];
t("query apps", () => { const r = S.query("fire", apps, [], []); assert.strictEqual(r[0].title, "Firefox"); assert.ok(!r.some(x => x.title === "Hidden")); });
t("query calc head", () => assert.strictEqual(S.query("5*5", apps, [], [])[0].title, "= 25"));
t("query convert head", () => assert.strictEqual(S.query("10 km to mi", apps, [], [])[0].kind, "calc"));
t("query actions", () => { const r = S.query("> dark", apps, [], []); assert.strictEqual(r[0].key, "dark"); });
t("query windows", () => { const r = S.query("@ term", apps, [{ title: "Terminal", appId: "foot" }], []); assert.strictEqual(r[0].kind, "win"); });
t("query clipboard", () => { const r = S.query("# hel", apps, [], ["12\thello world", "13\tbye"]); assert.strictEqual(r[0].ref, "12"); });
t("query empty lists apps A-Z", () => assert.strictEqual(JSON.stringify(S.query("", apps, [], []).map(x => x.title)), JSON.stringify(["Firefox", "Foot"])));
// palette helpers
t("palette: 8 accents, 2 palettes", () => { assert.strictEqual(Object.keys(P.accents).length, 8); assert.ok(P.palettes.dark && P.palettes.light); });
t("accentText: dark mode unchanged", () => assert.strictEqual(P.accentText("#6FBEE9", true), "#6FBEE9"));
const lum = h => { const c = [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16) / 255).map(v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)); return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; };
t("accentText: light mode >= 4.5:1 on white for every accent", () => { for (const k of Object.keys(P.accents)) { const h = P.accentText(P.accents[k].hex, false); assert.ok(1.05 / (lum(h) + 0.05) >= 4.5, k + " " + h); } });
t("nearestAccent", () => assert.strictEqual(P.nearestAccent(111, 190, 233), "blue"));
console.log("\n" + n + " JS tests passed");
