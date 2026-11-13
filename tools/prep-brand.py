#!/usr/bin/env python3
"""One-off: key the supplied logo JPEGs (flat colors on navy) into clean transparent PNG masters.
Needs Pillow+numpy. Outputs are committed in design/brand/, so normal builds do not need this."""
import numpy as np, os
from PIL import Image
B = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "design", "brand")
def key(src, fgs, bg):
    a = np.asarray(Image.open(os.path.join(B, src)).convert("RGB"), dtype=np.float32)
    bg = np.array(bg, np.float32); best_r = np.full(a.shape[:2], 1e9, np.float32)
    alpha = np.zeros(a.shape[:2], np.float32); col = np.zeros(a.shape, np.float32)
    for f in fgs:
        f = np.array(f, np.float32); v = f - bg
        t = ((a - bg) @ v) / (v @ v); r = np.linalg.norm(a - (bg + t[..., None]*v), axis=2)
        m = r < best_r; best_r = np.where(m, r, best_r); alpha = np.where(m, np.clip(t, 0, 1), alpha)
        col = np.where(m[..., None], f, col)
    alpha = np.where(alpha < 0.07, 0, alpha); alpha = np.where(alpha > 0.93, 1, alpha)
    return Image.fromarray(np.dstack([col, alpha*255]).astype(np.uint8), "RGBA")
BG, BLUE, TEAL = (31, 34, 53), (111, 190, 233), (122, 216, 205)
mark = key("mark-source.jpg", [BLUE, TEAL], BG); box = mark.getbbox(); mark = mark.crop(box)
side = max(mark.size); sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
sq.paste(mark, ((side-mark.width)//2, (side-mark.height)//2)); sq.save(os.path.join(B, "aether-mark-master.png"))
for s in (512, 256, 128, 64, 48): sq.resize((s, s), Image.LANCZOS).save(os.path.join(B, "aether-mark-%d.png" % s))
lk = key("lockup-source.jpg", [BLUE, TEAL, (255, 255, 255)], BG); lk = lk.crop(lk.getbbox()); lk.save(os.path.join(B, "aether-lockup.png"))
print("mark", sq.size, "lockup", lk.size)
