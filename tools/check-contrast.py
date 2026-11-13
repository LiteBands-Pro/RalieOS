#!/usr/bin/env python3
"""WCAG contrast check for every palette token pair, both themes, all 8 accents. Exits 1 on failure."""
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = json.load(open(os.path.join(ROOT, "design", "tokens.json")))
def lum(h):
    f = lambda c: c/12.92 if c <= 0.03928 else ((c+0.055)/1.055)**2.4
    r, g, b = [f(int(h[i:i+2], 16)/255) for i in (1, 3, 5)]; return .2126*r + .7152*g + .0722*b
def cr(a, b): la, lb = sorted((lum(a), lum(b)), reverse=True); return (la+.05)/(lb+.05)
def mix(a, b, t): return "#" + "".join("%02X" % round(int(a[i:i+2], 16)*(1-t) + int(b[i:i+2], 16)*t) for i in (1, 3, 5))
fail = 0
def chk(name, a, b, need):
    global fail; r = cr(a, b); bad = r < need; fail += bad
    print("%s %-44s %5.2f (need %.1f)" % ("FAIL" if bad else " ok ", name, r, need))
for m, p in T["palettes"].items():
    for bgk in ("bg", "surface", "raised", "overlay"):
        chk("%s text on %s" % (m, bgk), p["text"], p[bgk], 7); chk("%s dim on %s" % (m, bgk), p["dim"], p[bgk], 4.5)
    chk("%s faint on surface (large/decor only)" % m, p["faint"], p["surface"], 3)
    for k in ("danger", "ok", "warn"): chk("%s %s on surface" % (m, k), p[k], p["surface"], 3)
    for n, h in T["accents"].items():
        d = T["palettes"]["dark"]["bg"]; on = d if cr(h, d) > cr(h, "#FFFFFF") else "#FFFFFF"   # same rule as build-assets on()
        chk("%s onAccent on %s" % (m, n), on, h, 4.5)
        txt = h
        if m == "light":
            for _ in range(10):
                if cr(txt, p["surface"]) >= 4.5: break
                txt = mix(txt, "#000000", .12)
        chk("%s accentText %s on surface" % (m, n), txt, p["surface"], 3 if m == "dark" else 4.5)
print("\n%d failure(s)" % fail); sys.exit(1 if fail else 0)
