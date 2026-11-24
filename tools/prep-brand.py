#!/usr/bin/env python3
"""One-off: key the supplied Ralie OS logo JPEGs (gradient artwork on a flat navy ground) into clean
transparent PNG masters. Needs Pillow+numpy. Outputs are committed in design/brand/, so normal builds do not need this.
Sources: design/brand/mark-source.jpg (square R mark) and design/brand/lockup-source.jpg (mark + "RalieOS" + "LIGHT AS AIR")."""
import numpy as np, os
from PIL import Image
B = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "design", "brand")
LO, HI = 14.0, 44.0   # colour distance from the ground: below LO = transparent, above HI = opaque
def key(src):
    a = np.asarray(Image.open(os.path.join(B, src)).convert("RGB"), dtype=np.float32)
    h, w = a.shape[:2]
    bg = np.median(np.concatenate([a[:8, :8].reshape(-1, 3), a[:8, -8:].reshape(-1, 3),
                                   a[-8:, :8].reshape(-1, 3), a[-8:, -8:].reshape(-1, 3)]), axis=0)
    d = np.linalg.norm(a - bg, axis=2)
    alpha = np.clip((d - LO) / (HI - LO), 0, 1)
    # un-premultiply anti-aliased edge pixels against the ground so no navy fringe remains
    col = bg + (a - bg) / np.maximum(alpha, 0.05)[..., None]
    col = np.clip(col, 0, 255)
    return Image.fromarray(np.dstack([col, alpha * 255]).astype(np.uint8), "RGBA")
mark = key("mark-source.jpg"); mark = mark.crop(mark.getbbox())
side = max(mark.size); sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
sq.paste(mark, ((side - mark.width) // 2, (side - mark.height) // 2)); sq.save(os.path.join(B, "ralie-mark-master.png"))
for s in (512, 256, 128, 64, 48): sq.resize((s, s), Image.LANCZOS).save(os.path.join(B, "ralie-mark-%d.png" % s))
lk = key("lockup-source.jpg"); lk = lk.crop(lk.getbbox()); lk.save(os.path.join(B, "ralie-lockup.png"))
print("mark", sq.size, "lockup", lk.size)
