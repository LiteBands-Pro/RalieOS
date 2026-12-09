#!/usr/bin/env python3
"""Generate themes, icons, logo, sounds and QML palette from design/tokens.json.
Usage: build-assets.py [OUT]                    full build
       build-assets.py --variant MODE HEX OUT   one custom-accent theme (GTK/Qt/foot variant)"""
import json, math, os, struct, sys, wave, zlib
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOK = os.environ.get("RALIE_TOKENS", os.path.join(ROOT, "design", "tokens.json"))
T = json.load(open(TOK)); PAL, ACC = T["palettes"], T["accents"]

def rgb(h): return [int(h[i:i+2], 16) for i in (1, 3, 5)]
def lum(h):
    f = lambda c: c/255/12.92 if c/255 <= 0.03928 else ((c/255+0.055)/1.055)**2.4
    r, g, b = map(f, rgb(h)); return 0.2126*r + 0.7152*g + 0.0722*b
def on(h):
    d = PAL["dark"]["bg"]
    return d if (lum(h)+0.05)/(lum(d)+0.05) > 1.05/(lum(h)+0.05) else "#FFFFFF"
def put(out, rel, data):
    p = os.path.join(out, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb" if isinstance(data, bytes) else "w").write(data)

def gtk(p, a):
    c = dict(accent_bg_color=a["hex"], accent_fg_color=a["on"], accent_color=a["hex"],
      window_bg_color=p["bg"], window_fg_color=p["text"], view_bg_color=p["surface"], view_fg_color=p["text"],
      headerbar_bg_color=p["surface"], headerbar_fg_color=p["text"], headerbar_border_color=p["border"],
      card_bg_color=p["raised"], card_fg_color=p["text"], popover_bg_color=p["overlay"], popover_fg_color=p["text"],
      dialog_bg_color=p["surface"], dialog_fg_color=p["text"], sidebar_bg_color=p["surface"], sidebar_fg_color=p["text"],
      destructive_bg_color=p["danger"], error_bg_color=p["danger"], success_bg_color=p["ok"], warning_bg_color=p["warn"],
      theme_bg_color=p["bg"], theme_fg_color=p["text"], theme_base_color=p["surface"], theme_text_color=p["text"],
      theme_selected_bg_color=a["hex"], theme_selected_fg_color=a["on"], borders=p["border"],
      insensitive_fg_color=p["dim"], theme_unfocused_bg_color=p["bg"], theme_unfocused_fg_color=p["dim"])
    r = T["radius"]["md"]
    rules = ("button, entry, spinbutton, combobox, .card { border-radius: %dpx; background-image: none; box-shadow: none; }\n"
             "headerbar, .titlebar, toolbar, .toolbar { background-image: none; box-shadow: none; }\n"
             "window.csd { border-radius: %dpx; box-shadow: 0 4px 16px rgba(0,0,0,0.25); }\n") % (r, r)
    return "".join("@define-color %s %s;\n" % kv for kv in c.items()) + rules
def qt(p, a):
    A = lambda h: "#ff" + h[1:].lower()
    act = [p["text"], p["raised"], p["raised"], p["border"], p["border"], p["border"], p["text"], "#FFFFFF", p["text"],
           p["surface"], p["bg"], "#000000", a["hex"], a["on"], a["hex"], a["hex"], p["raised"], p["bg"], p["raised"],
           p["text"], p["dim"], a["hex"]]
    dis = list(act)
    for i in (0, 6, 8): dis[i] = p["dim"]
    ln = lambda l: ", ".join(A(x) for x in l)
    return "[ColorScheme]\nactive_colors=%s\ninactive_colors=%s\ndisabled_colors=%s\n" % (ln(act), ln(act), ln(dis))
def variant(out, mode, name, hexv):
    p, a, d = PAL[mode], {"hex": hexv, "on": on(hexv)}, "themes/%s-%s/" % (mode, name)
    put(out, d+"gtk.css", gtk(p, a)); put(out, d+"qt6ct.conf", qt(p, a)); put(out, d+"foot.ini", foot_ini(mode))

ICONS = {
 "wifi": "M2 9a15 15 0 0 1 20 0 M5 12.5a10.5 10.5 0 0 1 14 0 M8.5 16a5.5 5.5 0 0 1 7 0 M12 19.5h.01",
 "bluetooth": "M7 7l10 10-5 5V2l5 5L7 17",
 "volume": "M4 9v6h4l5 4V5L8 9H4z M16.5 9a4 4 0 0 1 0 6 M19 6.5a8 8 0 0 1 0 11",
 "volume-mute": "M4 9v6h4l5 4V5L8 9H4z M17 9l5 6 M22 9l-5 6",
 "sun": "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z M12 2v2 M12 20v2 M2 12h2 M20 12h2 M4.9 4.9l1.4 1.4 M17.7 17.7l1.4 1.4 M4.9 19.1l1.4-1.4 M17.7 6.3l1.4-1.4",
 "battery": "M3 8h15a1 1 0 0 1 1 1v6a1 1 0 0 1-1 1H3a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1z M21 11v2",
 "bell": "M6 16V11a6 6 0 0 1 12 0v5l2 2H4l2-2z M10 21h4",
 "bell-off": "M6 16V11a6 6 0 0 1 12 0v5l2 2H4l2-2z M10 21h4 M3 3l18 18",
 "moon": "M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z",
 "power": "M12 3v9 M6.3 6.8a8 8 0 1 0 11.4 0",
 "lock": "M6 11h12v9H6z M8 11V8a4 4 0 0 1 8 0v3",
 "grid": "M4 4h7v7H4z M13 4h7v7h-7z M4 13h7v7H4z M13 13h7v7h-7z",
 "search": "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z M16.5 16.5L21 21",
 "mic": "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3z M5 11a7 7 0 0 0 14 0 M12 18v3",
 "camera": "M3 7h4l2-3h6l2 3h4v12H3z M12 10a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z",
 "screen": "M3 5h18v12H3z M8 21h8 M12 17v4",
 "x": "M5 5l14 14 M19 5L5 19",
 "sliders": "M4 7h10 M18 7h2 M4 17h2 M10 17h10 M16 4v6 M8 14v6",
 "check": "M5 12.5l4.5 4.5L19 7.5",
 "chevron": "M9 5l7 7-7 7",
 "layout": "M3 4h18v16H3z M12 4v16 M12 12h9",
 "history": "M4 12a8 8 0 1 0 2.5-5.8 M4 4v4h4 M12 8v4l3 2",
}
def icons(out):
    for n, d in ICONS.items():
        put(out, "icons/%s.svg" % n, '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"><path d="%s"/></svg>\n' % (T["stroke"], d))
    put(out, "shell/icons.js", ".pragma library\nvar stroke = %s;\nvar paths = %s;\n" % (T["stroke"], json.dumps(ICONS)))

def png(w, h, px):
    raw = b"".join(b"\x00" + px[y*w*4:(y+1)*w*4] for y in range(h))
    def ch(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t+d) & 0xffffffff)
    return b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b"")
def solid(w, h, c): return png(w, h, bytes(c + [255]) * (w*h))
def grub_select(out, c, r=8):
    """Rounded highlight for the GRUB menu: a 3x3 slice set (select_nw/n/ne/w/c/e/sw/s/se.png), anti-aliased corners, flat fill."""
    S = 3 * r
    def cover(x, y):                      # coverage of pixel (x,y) inside a rounded rect S x S
        cx = min(max(x + .5, r), S - r); cy = min(max(y + .5, r), S - r)
        d = math.hypot(x + .5 - cx, y + .5 - cy)
        return max(0.0, min(1.0, r + .5 - d))
    names = [["nw", "n", "ne"], ["w", "c", "e"], ["sw", "s", "se"]]
    for j in range(3):
        for i in range(3):
            px = bytearray()
            for y in range(r):
                for x in range(r):
                    px += bytes(c + [int(round(255 * cover(i * r + x, j * r + y)))])
            put(out, "grub/select_%s.png" % names[j][i], png(r, r, bytes(px)))
def logos(out):
    """Brand mark/lockup come from design/brand (supplied logo, keyed to transparent)."""
    B = os.path.join(ROOT, "design", "brand"); rd = lambda n: open(os.path.join(B, n), "rb").read()
    for sz in (512, 256, 128, 64, 48):
        put(out, "logo/ralie-mark-%d.png" % sz, rd("ralie-mark-%d.png" % sz))
        put(out, "icons/hicolor/%dx%d/apps/ralie-logo.png" % (sz, sz), rd("ralie-mark-%d.png" % sz))
    put(out, "logo/ralie-lockup.png", rd("ralie-lockup.png"))
    put(out, "plymouth/logo.png", rd("ralie-mark-256.png"))
    put(out, "plymouth/lockup.png", rd("ralie-lockup.png"))
    put(out, "plymouth/bar.png", solid(8, 8, rgb(PAL["dark"]["text"]))); put(out, "plymouth/bar-accent.png", solid(8, 8, rgb(ACC["blue"])))
    grub_select(out, rgb(PAL["dark"]["overlay"]))
    put(out, "grub/logo.png", rd("ralie-mark-64.png"))
    put(out, "syslinux/splash.png", solid(640, 480, rgb(PAL["dark"]["bg"])))    # BIOS live menu: flat navy, replaces archiso's Arch logo

def tone(out, name, notes, vol=0.35, sr=44100):
    fr = bytearray()
    for f, d in notes:
        n = int(sr*d)
        for i in range(n):
            t = i/sr; env = min(1, i/(0.01*sr)) * math.exp(-4*t/d)
            v = math.sin(2*math.pi*f*t) + 0.25*math.sin(4*math.pi*f*t)
            fr += struct.pack("<h", int(max(-1, min(1, v*env*vol))*32767))
    p = os.path.join(out, "sounds/ralie/stereo/%s.wav" % name); os.makedirs(os.path.dirname(p), exist_ok=True)
    with wave.open(p, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(bytes(fr))
def sounds(out):
    tone(out, "boot", [(523.25, .28), (783.99, .5)]); tone(out, "notify", [(1318.5, .3)], .28)
    tone(out, "unlock", [(783.99, .1), (1046.5, .22)]); tone(out, "lock", [(1046.5, .1), (783.99, .22)])
    put(out, "sounds/ralie/index.theme", "[Sound Theme]\nName=Ralie\nComment=Ralie OS sounds\nDirectories=stereo\n\n[stereo]\nOutputProfile=stereo\n")

def foot_ini(mode):
    """[main] + [colors-dark] / [colors-light]: foot 1.25+ prints one 'deprecated: [colors]' warning per key for the old [colors] section. Foot picks the section from the desktop color-scheme, which ralie-theme sets together with this file. No cursor.color (older foot rejects it)."""
    a, p = T["ansi"][mode], PAL[mode]
    s = "[main]\nfont=%s:size=11\npad=12x12\nshell=bash --rcfile /usr/share/ralie/bashrc\n\n[colors-%s]\nforeground=%s\nbackground=%s\n" % (T["mono"], mode, p["text"][1:], p["bg"][1:])
    s += "".join("regular%d=%s\n" % (i, a[i]) for i in range(8)) + "".join("bright%d=%s\n" % (i, a[i+8]) for i in range(8))
    return s
def foot(out): put(out, "foot/foot.ini", foot_ini("dark"))

# Desktop (Caelestia) palette: Tailwind slate + sky, the same anchors tools/caelestia-scheme.py locks the shell to.
# GTK/Qt/foot get matching static defaults in every new home (tools/install-skel.sh), since nothing runs
# `caelestia scheme set` on first login (the shell reads the seeded scheme.json directly).
SLATE = dict(bg="#0F172A", surface="#1E293B", raised="#273449", overlay="#334155", border="#334155", text="#E2E8F0",
             dim="#94A3B8", faint="#64748B", danger="#F87171", ok="#4ADE80", warn="#FACC15")
SLATE_ACCENT = "#38BDF8"
def desktop(out):
    a = {"hex": SLATE_ACCENT, "on": "#082F49"}
    put(out, "desktop/gtk.css", gtk(SLATE, a))
    put(out, "desktop/qt6ct-colors.conf", qt(SLATE, a))
    ini = "[Settings]\ngtk-application-prefer-dark-theme=1\ngtk-font-name=%s 10\ngtk-icon-theme-name=Papirus-Dark\ngtk-cursor-theme-name=Adwaita\n" % T["font"]
    put(out, "desktop/gtk-settings.ini", ini)
    put(out, "desktop/qt6ct.conf", "[Appearance]\ncolor_scheme_path=/usr/share/ralie/desktop/qt6ct-colors.conf\ncustom_palette=true\n"
        "icon_theme=Papirus-Dark\nstyle=Fusion\n\n[Fonts]\nfixed=\"%s,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"\n"
        "general=\"%s,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\"\n" % (T["mono"], T["font"]))
    f = foot_ini("dark").replace("background=%s" % PAL["dark"]["bg"][1:], "background=%s" % SLATE["bg"][1:].lower())
    put(out, "desktop/foot.ini", f)

def palette_js(out):
    acc = {k: {"hex": v, "on": on(v), "rgb": rgb(v)} for k, v in ACC.items()}
    js = ".pragma library\nvar tokens = %s;\nvar accents = %s;\nvar palettes = %s;\n" % (
        json.dumps({k: T[k] for k in ("radius", "space", "type", "stroke", "motion")}), json.dumps(acc), json.dumps(PAL))
    js += ('function lum(h){var c=[1,3,5].map(function(i){var v=parseInt(h.substr(i,2),16)/255;return v<=0.03928?v/12.92:Math.pow((v+0.055)/1.055,2.4)});return 0.2126*c[0]+0.7152*c[1]+0.0722*c[2]}\n'
           'function on(h){var l=lum(h);return (l+0.05)/(lum("%s")+0.05)>1.05/(l+0.05)?"%s":"#FFFFFF"}\n'
           'function mix(a,b,t){var x=[1,3,5].map(function(i){return Math.round(parseInt(a.substr(i,2),16)*(1-t)+parseInt(b.substr(i,2),16)*t)});return "#"+x.map(function(v){return ("0"+v.toString(16)).slice(-2)}).join("").toUpperCase()}\n'
           'function accentText(h,dark){if(dark)return h;var c=h;for(var i=0;i<10&&(1.05/(lum(c)+0.05))<4.5;i++)c=mix(c,"#000000",0.12);return c}\n'
           'function nearestAccent(r,g,b){var best="blue",bd=1e12;for(var k in accents){var a=accents[k].rgb,d=(a[0]-r)*(a[0]-r)+(a[1]-g)*(a[1]-g)+(a[2]-b)*(a[2]-b);if(d<bd){bd=d;best=k}}return best}\n')
    put(out, "shell/palette.js", js.replace("%s", PAL["dark"]["bg"]))

if __name__ == "__main__":
    if sys.argv[1:2] == ["--variant"]:
        _, _, mode, hexv, out = sys.argv
        h = "#" + hexv.lstrip("#").upper(); variant(out, mode, h[1:], h); sys.exit()
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "build", "generated")
    for m in PAL:
        for n, h in ACC.items(): variant(out, m, n, h)
    palette_js(out); icons(out); logos(out); sounds(out); foot(out); desktop(out)
    print("generated ->", out)
