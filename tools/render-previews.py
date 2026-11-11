#!/usr/bin/env python3
"""Design previews rendered from design/tokens.json with Pillow. These are MOCKUPS of the QML layouts
(same sizes, radii, colors, fonts), not captures of a running session. Output: docs/previews/*.png"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = json.load(open(os.path.join(ROOT, "design/tokens.json"))); P = T["palettes"]["dark"]; A = T["accents"]
OUT = os.path.join(ROOT, "docs", "previews"); os.makedirs(OUT, exist_ok=True)
S, W, H = 2, 1920, 1080
FD = "/usr/share/fonts/opentype/inter/"
def font(sz, w="Regular"): return ImageFont.truetype(FD + "Inter-%s.otf" % w, int(sz * S))
def hx(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))
def mark(sz): return Image.open(os.path.join(ROOT, "design/brand/aether-mark-512.png")).convert("RGBA").resize((int(sz*S), int(sz*S)), Image.LANCZOS)

class C:
    def __init__(self, w=W, h=H): self.im = Image.new("RGB", (w*S, h*S), hx(P["bg"])); self.d = ImageDraw.Draw(self.im, "RGBA")
    def rr(self, x, y, w, h, r=0, fill=None, line=None, lw=1):
        if fill is None and line is None: return
        self.d.rounded_rectangle([x*S, y*S, (x+w)*S-1, (y+h)*S-1], radius=r*S, fill=fill and (hx(fill) if isinstance(fill, str) else fill), outline=line and hx(line), width=lw*S)
    def ell(self, x, y, w, h, fill=None, line=None, lw=1): self.d.ellipse([x*S, y*S, (x+w)*S-1, (y+h)*S-1], fill=fill and hx(fill), outline=line and hx(line), width=lw*S)
    def t(self, x, y, s, sz=14, col=None, w="Regular", anchor="la"): self.d.text((x*S, y*S), s, font=font(sz, w), fill=hx(col or P["text"]), anchor=anchor)
    def ln(self, pts, col, lw=1.5): self.d.line([(a*S, b*S) for a, b in pts], fill=hx(col), width=int(lw*S), joint="curve")
    def paste(self, img, x, y): self.im.paste(img, (int(x*S), int(y*S)), img)
    def save(self, n): self.im.resize((self.im.width//S, self.im.height//S), Image.LANCZOS).save(os.path.join(OUT, n)); print("wrote", n)

def wallpaper(c, acc=A["blue"]):
    u = min(W, H); d = u*0.55; c.ell(W*0.58, H*0.68 - d*0.7, d, d, fill=acc); c.rr(0, H*0.68, W, H*0.32, 0, fill=P["surface"])

def bar(c):
    c.rr(0, 0, W, 32, 0, fill=P["bg"]); c.t(W/2, 16, "Wed 11 Nov   14:32", 14, anchor="mm")
    for i in range(2):  # grid icon
        for j in range(2): c.rr(16+i*8, 8+j*8, 6, 6, 1, line=P["text"], lw=1)
    for i, f in enumerate([1, 0, 0, 0]):  # workspace pills
        c.rr(48 + (0 if i == 0 else 24 + (i-1)*14), 12, 24 if f else 8, 8, 4, fill=A["blue"] if f else P["border"])
    c.t(140, 16, "Terminal", 13, P["dim"], anchor="lm")
    x = W - 24
    c.t(x, 16, "87%", 12, anchor="rm"); x -= 40; c.rr(x-18, 11, 18, 10, 2, line=P["text"]); c.rr(x-16, 13, 12, 6, 1, fill=P["text"]); x -= 36
    c.d.arc([ (x-8)*S, 9*S, (x+8)*S, 25*S], 220, 320, fill=hx(P["text"]), width=2*S); c.d.arc([(x-4)*S, 13*S, (x+4)*S, 21*S], 220, 320, fill=hx(P["text"]), width=2*S); x -= 32
    c.ell(x-10, 6, 20, 20, fill=P["warn"]); c.rr(x-2, 10, 4, 7, 2, fill=P["bg"]); c.ln([(x-5, 15), (x-5, 16)], P["bg"]); x -= 8

def window(c, x, y, w, h, title, body="", active=True):
    c.rr(x+2, y+6, w, h, 12, fill=(0, 0, 0, 70))                      # subtle shadow
    c.rr(x, y, w, h, 12, fill=P["surface"], line=A["blue"] if active else P["border"], lw=2)
    c.d.rounded_rectangle([x*S+2*S, y*S+2*S, (x+w)*S-2*S, (y+32)*S], radius=10*S, fill=hx(P["surface"]), corners=(True, True, False, False))
    c.t(x+14, y+17, title, 11, P["text"], anchor="lm")
    bx = x + w - 12 - 24                                              # close, max, min (right aligned)
    c.rr(bx, y+4, 24, 24, 8, fill=P["danger"]); c.ln([(bx+8, y+12), (bx+16, y+20)], P["bg"], 2); c.ln([(bx+16, y+12), (bx+8, y+20)], P["bg"], 2)
    bx -= 28; c.rr(bx, y+4, 24, 24, 8, fill=P["raised"]); c.rr(bx+7, y+11, 10, 10, 2, line=P["text"])
    bx -= 28; c.rr(bx, y+4, 24, 24, 8, fill=P["raised"]); c.ln([(bx+7, y+17), (bx+17, y+17)], P["text"], 2)
    return body

ICON = [("Firefox", "#F29A4A", "F"), ("Terminal", "#5BCB8B", ">_"), ("Files", "#6FBEE9", "i"), ("Editor", "#9B8CFF", "T"), ("Media", "#F27DB0", "▶"), ("Settings", "#7AD8CD", "S")]
def dock(c, active=1, hover=None, minimized=None):
    n = len(ICON); w = n*48 + (n-1)*8 + 16; h = 64; x = (W-w)/2; y = H - 8 - h - 4
    c.rr(x, y, w, h, 20, fill=P["surface"], line=P["border"])
    for i, (nm, col, g) in enumerate(ICON):
        ix = x + 8 + i*56; iy = y + 8; s = 1.2 if i == hover else 1; sz = 40*s
        c.rr(ix+4-(sz-40)/2, iy+4-(sz-40)/2 - (4 if i == hover else 0), sz, sz, 10*s, fill=col); c.t(ix+24, iy+24-(4 if i == hover else 0), g, 18*s, P["bg"], "Bold", "mm")
        if i in (0, 1, 2): c.rr(ix+24-(8 if i == active else 2), y+h-8, 16 if i == active else 4, 4, 2, fill=A["blue"] if i == active else P["dim"])
    return x, y, w, h

def terminal(c, x, y, w, h):
    c.t(x+16, y+48, "aether@aether:~$ ./scripts/measure.sh", 13, P["ok"]); 
    for i, s in enumerate(["RAM used:  352 MB  (target < 500)   PASS", "Boot time: 11.8s  (target < 15 s)   PASS", "Idle CPU:  0.4%   (target < 1%)     PASS"]): c.t(x+16, y+76+i*22, s, 13, P["text"])
    c.t(x+16, y+160, "aether@aether:~$", 13, P["ok"]); c.rr(x+148, y+161, 8, 16, 0, fill=A["blue"])
def files(c, x, y, w, h):
    for i, nm in enumerate(["Documents", "Downloads", "Pictures", "Music", "Videos"]):
        c.rr(x+16, y+48+i*44, w-32, 36, 8, fill=P["raised"] if i == 1 else None); c.rr(x+28, y+58+i*44, 20, 16, 4, fill=A["teal"]); c.t(x+60, y+66+i*44, nm, 13, anchor="lm")

def desktop(c, extra=None):
    wallpaper(c); window(c, 220, 120, 860, 520, "Files", active=False); files(c, 220, 120, 860, 520)
    window(c, 300, 200, 900, 540, "Terminal — aether@aether"); c.rr(302, 234, 896, 504, 0, fill=P["bg"]); terminal(c, 300, 200, 900, 540)
    bar(c); return dock(c)

def p_desktop():
    c = C(); desktop(c); c.save("01-desktop.png")
def p_launcher():
    c = C(); desktop(c); c.d.rectangle([0, 0, W*S, H*S], fill=(0, 0, 0, 90))
    x, y, w = (W-640)/2, H*0.18, 640; rows = [("= 3.1069 mi", "Enter to copy", None), ("Firefox", "Web Browser", "#F29A4A"), ("Files", "File Manager", "#6FBEE9"), ("Settings", "Aether Settings", "#7AD8CD")]
    c.rr(x, y, w, 64+len(rows)*48, 20, fill=P["surface"], line=P["border"])
    c.ln([(x+30, y+30), (x+36, y+36)], P["dim"], 2); c.ell(x+22, y+22, 12, 12, line=P["dim"], lw=2); c.t(x+56, y+32, "5 km to mi", 18, anchor="lm")
    for i, (a, b, col) in enumerate(rows):
        ry = y+64+i*48
        if i == 0: c.rr(x, ry, w, 48, 0, fill=P["raised"])
        if col: c.rr(x+24, ry+12, 24, 24, 6, fill=col)
        else: c.ln([(x+28, ry+25), (x+34, ry+31), (x+44, ry+19)], A["blue"], 2.5)
        c.t(x+64, ry+17, a, 14, anchor="lm"); c.t(x+64, ry+34, b, 12, P["dim"], anchor="lm")
    c.save("02-launcher.png")
def p_panel():
    c = C(); desktop(c); x, y, w, h = W-8-376, 40, 376, H-48-8-80
    c.rr(x, y, w, h, 20, fill=P["surface"], line=P["border"]); px = x+16
    for i, (n, on) in enumerate([("Quick", 1), ("Alerts", 0), ("Network", 0)]):
        c.rr(px, y+16, 88, 40, 12, fill=A["blue"] if on else P["raised"]); c.t(px+44, y+36, n, 14, P["bg"] if on else P["text"], anchor="mm"); px += 96
    tiles = [("Wi-Fi", 1), ("Bluetooth", 1), ("Do not disturb", 0), ("Dark", 0), ("Mic muted", 0), ("Camera off", 0), ("Reduce motion", 0), ("Blur", 0)]
    for i, (n, on) in enumerate(tiles):
        tx, ty = x+16+(i%2)*172, y+72+(i//2)*48; c.rr(tx, ty, 164, 40, 12, fill=A["blue"] if on else P["raised"]); c.ell(tx+14, ty+14, 12, 12, line=P["bg"] if on else P["text"], lw=2); c.t(tx+36, ty+20, n, 13, P["bg"] if on else P["text"], anchor="lm")
    for k, v in enumerate([.64, .45]):
        sy = y+72+4*48+24+k*40; c.rr(x+56, sy-4, 300, 8, 4, fill=P["border"]); c.rr(x+56, sy-4, 300*v, 8, 4, fill=A["blue"]); c.ell(x+56+(300-16)*v, sy-8, 16, 16, fill=P["text"]); c.ell(x+20, sy-8, 16, 16, line=P["text"], lw=2)
    py = y+72+4*48+110
    for i, (n, on) in enumerate([("Saver", 0), ("Balanced", 1), ("Perf", 0)]): bx = x+16+[0, 96, 216][i]; c.rr(bx, py, [88, 112, 72][i], 40, 12, fill=A["blue"] if on else P["raised"]); c.t(bx+[44, 56, 36][i], py+20, n, 13, P["bg"] if on else P["text"], anchor="mm")
    fy = py+56
    for i, (n, on) in enumerate([("Off", 1), ("Work", 0), ("Game", 0), ("Quiet", 0)]): bx = x+16+i*84; c.rr(bx, fy, 76, 40, 12, fill=A["blue"] if on else P["raised"]); c.t(bx+38, fy+20, n, 13, P["bg"] if on else P["text"], anchor="mm")
    c.save("03-quick-panel.png")
def p_snap():
    c = C(); wallpaper(c); window(c, 160, 140, 700, 460, "Files", active=False); files(c, 160, 140, 700, 460)
    c.rr(8, 40, W/2-16, H-40-80-8-8, 20, fill=(*hx(A["blue"]), 56), line=A["blue"], lw=2)   # preview for left-half
    window(c, 520, 360, 760, 460, "Terminal — dragging to the left edge"); c.rr(522, 394, 756, 424, 0, fill=P["bg"])
    bar(c); dock(c); c.t(W/2, 70+0, "", 1); c.save("04-snap-preview.png")
def p_switcher():
    c = C(); desktop(c); c.d.rectangle([0, 0, W*S, H*S], fill=(0, 0, 0, 90)); n = 4; cw = 176; w = n*cw + (n-1)*16 + 32; x, y = (W-w)/2, H/2-88
    c.rr(x, y, w, 176, 20, fill=P["surface"], line=P["border"])
    for i, (t, col) in enumerate([("Terminal", P["bg"]), ("Files", P["surface"]), ("Firefox", P["raised"]), ("Editor", P["bg"])]):
        cx = x+16+i*(cw+16); c.rr(cx, y+16, cw, 144, 12, fill=P["raised"] if i == 1 else None, line=A["blue"] if i == 1 else None, lw=2)
        c.rr(cx+8, y+24, 160, 100, 6, fill=col, line=P["border"]); c.t(cx+88, y+142, t, 12, anchor="mm")
    c.save("05-alt-tab.png")
def p_login():
    c = C(); c.paste(mark(96), W/2-48, H/2-190); c.t(W/2, H/2-60, "Welcome", 24, w="Bold", anchor="mm")
    c.rr(W/2-180, H/2-24, 360, 48, 24, fill=P["raised"], line=P["border"], lw=2); c.t(W/2, H/2, "aether", 16, anchor="mm")
    c.rr(W/2-180, H/2+40, 360, 48, 24, fill=P["raised"], line=A["blue"], lw=2); c.t(W/2, H/2+64, "● ● ● ● ● ●", 16, A["blue"], anchor="mm"); c.save("06-login.png")
def p_boot():
    c = C(); c.paste(mark(256), W/2-128, H/2-160); c.rr(W/2-120, H/2+170, 240, 4, 2, fill=(*hx(P["text"]), 38)); c.rr(W/2-120, H/2+170, 150, 4, 2, fill=A["blue"]); c.save("07-plymouth-boot.png")
def p_lock():
    c = C(); c.paste(mark(64), W/2-32, H*0.36-120); c.t(W/2, H*0.36+50, "14:32", 96, anchor="mm"); c.t(W/2, H*0.36+130, "Wednesday, 11 November", 18, P["dim"], anchor="mm")
    c.rr(W/2-160, H*0.36+190, 320, 48, 24, fill=P["raised"], line=P["border"], lw=2); c.t(W/2, H*0.36+214, "Password", 15, P["dim"], anchor="mm"); c.save("08-lock.png")
def p_installer():
    c = C(1100, 720); c.rr(0, 0, 1100, 720, 0, fill=P["bg"]); c.rr(0, 0, 240, 720, 0, fill=P["bg"]); c.d.line([(240*S, 0), (240*S, 720*S)], fill=hx(P["border"]), width=S)
    c.paste(mark(56), 24, 24)
    for i, (n, on) in enumerate([("Welcome", 0), ("Location", 0), ("Keyboard", 0), ("Partitions", 1), ("Users", 0), ("Summary", 0), ("Install", 0)]):
        y = 120 + i*44; c.rr(12, y, 216, 36, 8, fill=A["blue"] if on else None); c.t(28, y+18, n, 14, P["bg"] if on else P["text"], anchor="lm")
    c.t(280, 40, "Choose how to install", 22, w="Bold")
    for i, (n, d, on) in enumerate([("Erase disk", "Btrfs + snapshots, optional encryption", 1), ("Replace a partition", "", 0), ("Manual partitioning", "", 0)]):
        y = 100+i*80; c.rr(280, y, 780, 64, 12, fill=P["surface"], line=A["blue"] if on else P["border"], lw=2); c.ell(300, y+22, 20, 20, line=A["blue"] if on else P["dim"], lw=2)
        if on: c.ell(305, y+27, 10, 10, fill=A["blue"])
        c.t(336, y+24, n, 15, anchor="lm"); c.t(336, y+44, d, 12, P["dim"], anchor="lm")
    c.rr(280, 360, 24, 24, 6, fill=A["blue"]); c.ln([(286, 372), (291, 377), (299, 367)], P["bg"], 2.5); c.t(316, 372, "Encrypt system (LUKS)", 14, anchor="lm")
    c.rr(940, 640, 120, 40, 8, fill=A["blue"]); c.t(1000, 660, "Next", 14, P["bg"], "Bold", "mm"); c.rr(804, 640, 120, 40, 8, fill=P["raised"]); c.t(864, 660, "Back", 14, anchor="mm"); c.save("09-installer.png")
if __name__ == "__main__":
    for f in (p_desktop, p_launcher, p_panel, p_snap, p_switcher, p_login, p_boot, p_lock, p_installer): f()
