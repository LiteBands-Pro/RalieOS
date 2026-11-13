#!/usr/bin/env python3
"""Fetch and validate the wallpaper set from Wikimedia Commons (see wallpapers/list.tsv).
For every entry it asks the Commons API for license, author, size and SHA-1, REFUSES anything that is not
public domain / CC0 or is smaller than 3840x2160, downloads, verifies the SHA-1 against the API, converts to an exact
3840x2160 JPEG, pins a SHA-256 in wallpapers/wallpapers.lock, and (re)writes wallpapers/CREDITS.md from the live metadata.

Network behaviour: Wikimedia-style User-Agent (override with AETHER_UA), retries with exponential backoff on
429/5xx/timeouts (honours Retry-After), and a fast-fail once the network is known to be down.

Offline / rate-limit resilience: if fewer than 8 real photos could be obtained, every missing slug of list.tsv is filled with a
DETERMINISTIC generated gradient (pure Python, no ImageMagick/Pillow needed, byte-identical on every run, CC0). Generated files
are flagged in .meta/<slug>.json ("generated": true) and replaced by the real photo on the next online run.
  --fallback auto|never|always   (env AETHER_WALLPAPER_FALLBACK, default auto)
        auto   = generate only when fewer than 8 real photos are available
        never  = old behaviour: exit 2 when fewer than 8 photos
        always = do not touch the network at all; generate every missing slug (same as --offline)
  --offline    alias for --fallback always
  --mock DIR   offline test mode: DIR/<slug>.json = API reply, DIR/<slug>.src = the 'downloaded' file
  --verify     only check existing files against wallpapers.lock
Bundled project wallpapers (wallpapers/bundled/) are always installed and count towards the 8; the first one is the default.
With the two bundled wallpapers present, no generated gradients are created. Otherwise: 0 ok (>= 8 photos incl. generated), 2 fewer than 8."""
import argparse, hashlib, html, json, math, os, re, shutil, socket, struct, subprocess, sys, time
import urllib.error, urllib.parse, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); WP = os.path.join(ROOT, "wallpapers")
API = "https://commons.wikimedia.org/w/api.php"
OK_LICENSE = re.compile(r"^(public domain|pd([ -]|$)|cc0|cc 0|no restrictions|u\.?s\.? government work)", re.I)
MIN_W, MIN_H, NEED = 3840, 2160, 8
TRIES = int(os.environ.get("AETHER_HTTP_TRIES", "5"))
NET = {"down": False}


def user_agent():
    """Wikimedia policy: <client>/<version> (<contact>) <library>/<version>."""
    ua = os.environ.get("AETHER_UA", "").strip()
    if ua: return ua
    url = os.environ.get("AETHER_URL", "https://aether-os.invalid")
    return "AetherOS-wallpaper-fetch/1.1 (%s; build script; set AETHER_UA to add a contact e-mail) Python-urllib/%d.%d" % (url, sys.version_info[0], sys.version_info[1])
UA = user_agent()


def sha(path, algo):
    h = hashlib.new(algo)
    with open(path, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""): h.update(b)
    return h.hexdigest()
def clean(s): return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", "", s or ""))).strip()
def entries():
    out = []
    for l in open(os.path.join(WP, "list.tsv")):
        if l.strip() and not l.startswith("#"):
            p = l.rstrip("\n").split("\t"); out.append((p[0], p[1], p[2] if len(p) > 2 else ""))
    return out
def bundled():
    """Project-owned wallpapers shipped in wallpapers/bundled/ (bundled.tsv: slug, title, author, license). Always installed,
    never fetched, never overwritten by generated fallbacks; the first one is the default wallpaper."""
    out = []; d = os.path.join(WP, "bundled"); p = os.path.join(d, "bundled.tsv")
    if os.path.exists(p):
        for l in open(p):
            f = l.rstrip("\n").split("\t")
            if len(f) >= 4 and not l.startswith("#") and os.path.exists(os.path.join(d, f[0] + ".jpg")):
                out.append((f[0], {"title": f[1], "author": f[2], "license": f[3], "license_url": "", "source": "wallpapers/bundled/", "orig": "bundled", "category": "bundled"}))
    return out
def lock_read():
    p = os.path.join(WP, "wallpapers.lock"); d = {}
    if os.path.exists(p):
        for l in open(p):
            if l.strip() and not l.startswith("#"): h, n = l.split(); d[n] = h
    return d
def lock_write(d):
    with open(os.path.join(WP, "wallpapers.lock"), "w") as f:
        f.write("# sha256 of the final 3840x2160 JPEGs, pinned on first successful fetch (verify with --verify)\n")
        for n in sorted(d): f.write("%s  %s\n" % (d[n], n))


# ---------------------------------------------------------------- network with retries
def _retry_after(e):
    v = e.headers.get("Retry-After") if getattr(e, "headers", None) else None
    try: return min(120, max(1, int(v)))
    except (TypeError, ValueError): return None

def http_open(url, timeout):
    """urlopen with a Wikimedia-compliant UA; retries 429/5xx/timeouts with backoff. Marks the network down on connection failure."""
    if NET["down"]: raise RuntimeError("network unavailable (earlier request failed)")
    last = None
    for attempt in range(1, TRIES + 1):
        req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "*/*", "Accept-Encoding": "identity"})
        try:
            return urllib.request.urlopen(req, timeout=timeout)
        except urllib.error.HTTPError as e:
            last = e
            if e.code not in (429, 500, 502, 503, 504): raise
            wait = _retry_after(e) or min(60, 2 ** attempt * 2)
        except (urllib.error.URLError, socket.timeout, TimeoutError, ConnectionError) as e:
            last = e; wait = min(30, 2 ** attempt)
            if attempt >= 2 and isinstance(e, urllib.error.URLError) and not isinstance(e, urllib.error.HTTPError):
                NET["down"] = True; raise                     # DNS/connect failure twice: offline, stop waiting
        if attempt == TRIES: break
        print("    retry %d/%d in %ds (%s)" % (attempt, TRIES - 1, wait, last), flush=True)
        time.sleep(wait)
    raise last

def api_info(slug, title, mock):
    if mock: j = json.load(open(os.path.join(mock, slug + ".json")))
    else:
        q = urllib.parse.urlencode({"action": "query", "format": "json", "redirects": 1, "prop": "imageinfo",
                                    "iiprop": "url|size|sha1|extmetadata", "titles": "File:" + title})
        with http_open(API + "?" + q, 30) as r: j = json.load(r)
        if "error" in j: raise RuntimeError("API error: %s" % j["error"].get("info", j["error"]))
    page = next(iter(j["query"]["pages"].values()))
    if "imageinfo" not in page: raise RuntimeError("file not found on Commons")
    return page["imageinfo"][0]

def download(slug, url, dest, mock):
    if mock: shutil.copy(os.path.join(mock, slug + ".src"), dest); return
    last = None
    for i in range(3):                                         # whole-transfer retries (http_open already retries the connect)
        try:
            with http_open(url, 120) as r, open(dest, "wb") as f: shutil.copyfileobj(r, f)
            return
        except Exception as e:
            last = e
            if NET["down"] or i == 2: raise
            time.sleep(4 * (i + 1))
    raise last

def convert(src, dst):
    exe = shutil.which("magick") or shutil.which("convert")
    if not exe: raise RuntimeError("ImageMagick (convert/magick) is required to convert real photos")
    cmd = [exe, src, "-auto-orient", "-resize", "%dx%d^" % (MIN_W, MIN_H), "-gravity", "center", "-extent", "%dx%d" % (MIN_W, MIN_H),
           "-strip", "-interlace", "Plane", "-quality", "88", dst]
    subprocess.run(cmd, check=True)


# ---------------------------------------------------------------- deterministic fallback generator (stdlib only)
# Baseline JPEG, 4:4:4, quantisation table of all 1s, DC-only blocks (AC = EOB). The picture is a smooth low-frequency colour
# field sampled once per 8x8 block (480x270 blocks = 3840x2160), so it needs no DCT and no imaging library, and is byte-stable.
def _huff_codes(counts, symbols):
    codes, code, k = {}, 0, 0
    for ln in range(1, 17):
        for _ in range(counts[ln - 1]):
            codes[symbols[k]] = (code, ln); code += 1; k += 1
        code <<= 1
    return codes
_DC_COUNTS = [0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]          # standard JPEG luminance DC table (K.3)
_DC_SYMS = list(range(12))
_DC = _huff_codes(_DC_COUNTS, _DC_SYMS)
_AC_COUNTS = [1] + [0] * 15                                              # AC table with one symbol: 0x00 (EOB) = code '0'
_AC_SYMS = [0x00]

def _segment(marker, payload): return b"\xff" + bytes([marker]) + struct.pack(">H", len(payload) + 2) + payload

def encode_dc_jpeg(width, height, pixel_fn):
    """pixel_fn(bx, by) -> (r, g, b) floats 0..255 for the block at block coordinates. width/height must be multiples of 8."""
    assert width % 8 == 0 and height % 8 == 0
    bw, bh = width // 8, height // 8
    out = bytearray(b"\xff\xd8")
    out += _segment(0xE0, b"JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00")
    out += _segment(0xDB, b"\x00" + bytes([1] * 64))
    out += _segment(0xC0, b"\x08" + struct.pack(">HH", height, width) + b"\x03" + b"\x01\x11\x00" + b"\x02\x11\x00" + b"\x03\x11\x00")
    out += _segment(0xC4, b"\x00" + bytes(_DC_COUNTS) + bytes(_DC_SYMS))
    out += _segment(0xC4, b"\x10" + bytes(_AC_COUNTS) + bytes(_AC_SYMS))
    out += _segment(0xDA, b"\x03\x01\x00\x02\x00\x03\x00\x00\x3f\x00")
    acc = 0; nbits = 0; data = bytearray(); prev = [0, 0, 0]
    dcc = _DC
    seed = 0x2545F491                                                     # tiny deterministic dither (+-0.4 level) hides 8-bit banding
    for by in range(bh):
        for bx in range(bw):
            r, g, b = pixel_fn(bx, by)
            ycc = (0.299 * r + 0.587 * g + 0.114 * b,
                   128.0 - 0.168736 * r - 0.331264 * g + 0.5 * b,
                   128.0 + 0.5 * r - 0.418688 * g - 0.081312 * b)
            for c in range(3):
                seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
                v = ycc[c] + ((seed >> 16) & 0xFF) / 255.0 * 0.8 - 0.4
                dc = int(round(8.0 * (min(255.0, max(0.0, v)) - 128.0)))   # DC = 8 * mean(level - 128), quant 1
                diff = dc - prev[c]; prev[c] = dc
                size = abs(diff).bit_length()
                code, ln = dcc[size]
                acc = (acc << ln) | code; nbits += ln
                if size:
                    acc = (acc << size) | (diff if diff > 0 else diff + (1 << size) - 1); nbits += size
                acc = (acc << 1); nbits += 1                           # AC EOB = '0'
                while nbits >= 8:
                    nbits -= 8; byte = (acc >> nbits) & 0xFF; data.append(byte)
                    if byte == 0xFF: data.append(0)
                acc &= (1 << nbits) - 1
    if nbits:
        byte = ((acc << (8 - nbits)) | ((1 << (8 - nbits)) - 1)) & 0xFF; data.append(byte)
        if byte == 0xFF: data.append(0)
    out += data; out += b"\xff\xd9"
    return bytes(out)

# palettes per category: vertical gradient stops (pos 0..1 top->bottom, rgb) + glow tints. Dark enough for UI text on top.
_PAL = {
    "mountains":    ([(0.00, (18, 24, 56)), (0.45, (92, 64, 110)), (0.68, (232, 134, 92)), (0.74, (60, 44, 70)), (1.00, (10, 10, 20))], [(0.62, 0.64, (255, 190, 120))]),
    "sky":          ([(0.00, (6, 10, 28)), (0.55, (12, 40, 58)), (1.00, (4, 8, 16))], [(0.35, 0.40, (60, 255, 170)), (0.65, 0.30, (110, 90, 255))]),
    "abstract-light": ([(0.00, (10, 6, 28)), (1.00, (4, 2, 14))], [(0.25, 0.35, (255, 70, 170)), (0.70, 0.60, (60, 170, 255)), (0.50, 0.85, (150, 80, 255))]),
    "ocean":        ([(0.00, (30, 28, 72)), (0.50, (236, 120, 80)), (0.56, (30, 60, 110)), (1.00, (6, 18, 40))], [(0.50, 0.55, (255, 170, 100))]),
    "landscape":    ([(0.00, (28, 40, 84)), (0.50, (244, 160, 100)), (0.62, (96, 70, 60)), (1.00, (14, 16, 18))], [(0.55, 0.58, (255, 205, 130))]),
}
_PAL_DEFAULT = ([(0.00, (14, 20, 48)), (0.60, (70, 70, 120)), (1.00, (8, 8, 16))], [(0.5, 0.5, (170, 150, 255))])

def _lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

def make_field(slug, cat, bw=480, bh=270):
    """Smooth deterministic colour field for the slug (hash-seeded jitter of hue, glow position and aurora ribbons)."""
    h = hashlib.sha256(slug.encode()).digest()
    stops, glows = _PAL.get(cat, _PAL_DEFAULT)
    jit = [(h[i] / 255.0 - 0.5) for i in range(32)]
    # per-slug channel rotation of the palette keeps the 12 images distinct but in family
    rot = (h[0] % 3)
    def swap(c): return (c[rot % 3], c[(rot + 1) % 3], c[(rot + 2) % 3]) if h[1] % 5 == 0 else c
    stops = [(p, swap(c)) for p, c in stops]
    rows = []
    for y in range(bh):
        t = y / (bh - 1)
        for k in range(len(stops) - 1):
            if t <= stops[k + 1][0] or k == len(stops) - 2:
                p0, c0 = stops[k]; p1, c1 = stops[k + 1]
                rows.append(_lerp(c0, c1, min(1.0, max(0.0, (t - p0) / (p1 - p0 or 1))))); break
    gl = [(min(0.9, max(0.1, gx + jit[2 * i] * 0.25)), min(0.9, max(0.1, gy + jit[2 * i + 1] * 0.15)), swap(col), 0.20 + 0.06 * (h[8 + i] % 4))
          for i, (gx, gy, col) in enumerate(glows)]
    ribbon = cat in ("sky", "abstract-light")
    ph = [h[16 + i] / 255.0 * 6.2832 for i in range(4)]
    def fn(bx, by):
        x = bx / (bw - 1); y = by / (bh - 1)
        r, g, b = rows[by]
        for gx, gy, col, rad in gl:
            d2 = ((x - gx) * 1.78) ** 2 + (y - gy) ** 2          # 16:9 aspect
            w = math.exp(-d2 / (2 * rad * rad)) * 0.85
            r += (col[0] - r) * w; g += (col[1] - g) * w; b += (col[2] - b) * w
        if ribbon:
            band = max(0.0, math.sin(x * 5.0 + ph[0] + 1.6 * math.sin(y * 3.0 + ph[1]))) ** 6
            fade = math.exp(-((y - (0.38 + 0.1 * jit[5])) ** 2) / 0.03)
            k = band * fade * 0.55
            r += (60 - r) * k * 0.4; g += (255 - g) * k; b += (170 - b) * k * 0.7
        return r, g, b
    return fn

def generate_fallback(slug, cat, dst):
    data = encode_dc_jpeg(MIN_W, MIN_H, make_field(slug, cat))
    tmp = dst + ".tmp"
    with open(tmp, "wb") as f: f.write(data)
    os.replace(tmp, dst)


# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mock"); ap.add_argument("--verify", action="store_true"); ap.add_argument("--offline", action="store_true")
    ap.add_argument("--fallback", choices=("auto", "never", "always"), default=os.environ.get("AETHER_WALLPAPER_FALLBACK", "auto"))
    a = ap.parse_args()
    if a.fallback not in ("auto", "never", "always"): a.fallback = "auto"
    if a.offline: a.fallback = "always"
    os.makedirs(os.path.join(WP, ".meta"), exist_ok=True); lock = lock_read(); real = {}; failed = []
    if a.verify:
        bad = [n for n, h in lock.items() if not os.path.exists(os.path.join(WP, n)) or sha(os.path.join(WP, n), "sha256") != h]
        print("verify:", "OK, %d file(s)" % len(lock) if not bad else "MISMATCH %s" % bad); return 1 if bad else 0
    if not (shutil.which("magick") or shutil.which("convert")) and a.fallback != "always":
        print("  note: ImageMagick not found, real photos cannot be converted (pacman -S imagemagick); generated fallback will be used")
    ents = entries()
    bund = bundled()
    need = len(bund) if len(bund) >= 2 else NEED                            # the bundled pair is a complete wallpaper set on its own: no generated gradients needed
    for slug, m in bund:                                                    # bundled wallpapers: copied every run, offline or not
        src = os.path.join(WP, "bundled", slug + ".jpg"); dst = os.path.join(WP, slug + ".jpg")
        if not os.path.exists(dst) or sha(src, "sha256") != sha(dst, "sha256"): shutil.copyfile(src, dst)
        lock[slug + ".jpg"] = sha(dst, "sha256"); print("  bundle %-28s project wallpaper" % slug)
    for _once in (0,):
        for slug, title, cat in ents:
            dst = os.path.join(WP, slug + ".jpg"); meta_p = os.path.join(WP, ".meta", slug + ".json")
            try:
                m = json.load(open(meta_p)) if os.path.exists(meta_p) else None
                if m and not m.get("generated") and os.path.exists(dst) and lock.get(slug + ".jpg") == sha(dst, "sha256"):
                    print("  keep   %-28s (checksum matches lock)" % slug)
                else:
                    if a.fallback == "always": failed.append(slug); continue      # --offline: never touch the network
                    info = api_info(slug, title, a.mock); ext = info.get("extmetadata", {})
                    lic = clean(ext.get("LicenseShortName", {}).get("value", ""))
                    if not OK_LICENSE.search(lic): print("  SKIP   %-28s license '%s' is not public domain/CC0" % (slug, lic)); failed.append(slug); continue
                    if info["width"] < MIN_W or info["height"] < MIN_H: print("  SKIP   %-28s %dx%d is below %dx%d" % (slug, info["width"], info["height"], MIN_W, MIN_H)); failed.append(slug); continue
                    tmp = dst + ".src"; download(slug, info["url"], tmp, a.mock)
                    if sha(tmp, "sha1") != info["sha1"]: os.remove(tmp); print("  FAIL   %-28s sha1 mismatch against Commons" % slug); failed.append(slug); continue
                    convert(tmp, dst); os.remove(tmp); lock[slug + ".jpg"] = sha(dst, "sha256")
                    m = {"title": title, "author": clean(ext.get("Artist", {}).get("value", "")) or "see source page", "license": lic,
                         "license_url": clean(ext.get("LicenseUrl", {}).get("value", "")), "source": info.get("descriptionurl", ""),
                         "orig": "%dx%d" % (info["width"], info["height"]), "orig_sha1": info["sha1"], "category": cat}
                    json.dump(m, open(meta_p, "w"), indent=1); print("  ok     %-28s %s  %s" % (slug, m["orig"], lic)); time.sleep(0 if a.mock else 1)
                real[slug] = m
            except Exception as e:
                for junk in (dst + ".src",):
                    if os.path.exists(junk): os.remove(junk)
                print("  FAIL   %-28s %s" % (slug, e)); failed.append(slug)
    manual = os.path.join(WP, "manual.tsv")           # user-supplied photos: slug<TAB>title<TAB>author<TAB>license<TAB>source url
    manual_rows = []
    if os.path.exists(manual):
        for l in open(manual):
            p = l.rstrip("\n").split("\t")
            if len(p) >= 5 and not l.startswith("#") and os.path.exists(os.path.join(WP, p[0] + ".jpg")):
                manual_rows.append((p[0], {"title": p[1], "author": p[2], "license": p[3], "source": p[4], "license_url": "", "orig": "manual", "category": "manual"}))
                lock.setdefault(p[0] + ".jpg", sha(os.path.join(WP, p[0] + ".jpg"), "sha256"))
    # slugs that already have a hand-dropped JPEG (no metadata, not generated by us) count as available and are never overwritten
    for slug, title, cat in ents:
        dst = os.path.join(WP, slug + ".jpg"); meta_p = os.path.join(WP, ".meta", slug + ".json")
        if slug in failed and os.path.exists(dst) and not (os.path.exists(meta_p) and json.load(open(meta_p)).get("generated")) \
           and slug not in [r[0] for r in manual_rows]:
            real[slug] = {"title": title, "author": "see wallpapers/manual.tsv or source", "license": "user supplied", "source": "", "license_url": "", "orig": "manual", "category": cat}
    avail = len(real) + len([r for r in manual_rows if r[0] not in real]) + len(bund)
    generated = {}
    if a.fallback != "never" and avail < need:
        for slug, title, cat in ents:
            if slug in real or any(r[0] == slug for r in manual_rows): continue
            dst = os.path.join(WP, slug + ".jpg"); meta_p = os.path.join(WP, ".meta", slug + ".json")
            generate_fallback(slug, cat, dst); lock[slug + ".jpg"] = sha(dst, "sha256")
            m = {"title": "Generated fallback (%s)" % slug, "author": "Aether OS build (deterministic generator, tools/fetch_wallpapers.py)",
                 "license": "CC0-1.0 (generated)", "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
                 "source": "tools/fetch_wallpapers.py", "orig": "%dx%d" % (MIN_W, MIN_H), "category": cat, "generated": True}
            json.dump(m, open(meta_p, "w"), indent=1); generated[slug] = m
            print("  gen    %-28s deterministic fallback" % slug)
        print("\nWARNING: only %d real photo(s) available (offline, rate-limited or blocked): %d generated gradient wallpaper(s) were added.\n"
              "         They are valid placeholders matching wallpapers/list.tsv. Re-run tools/fetch-wallpapers.sh online for the real photos." % (avail, len(generated)))
    rows = [(slug, m, False) for slug, m in bund]                         # bundled wallpapers always come first (= default)
    for slug, title, cat in ents:                                         # list order = default priority
        if slug in real: rows.append((slug, real[slug], False))
        elif slug in generated: rows.append((slug, generated[slug], True))
    for slug, m in manual_rows:
        if slug not in real and slug not in generated: rows.append((slug, m, False))
    lock_write(lock)
    with open(os.path.join(WP, "CREDITS.md"), "w") as f:
        f.write("# Wallpaper credits\n\nGenerated by `tools/fetch-wallpapers.sh` from live Wikimedia Commons metadata. Only public-domain / CC0 works are accepted.\n"
                "Files are center-cropped and resized to 3840x2160; otherwise unmodified. Rows marked *generated* are deterministic placeholder gradients (CC0)\n"
                "created offline by the build; they are replaced by the real photo the next time the fetch succeeds.\n\n| File | Title | Author | License | Source |\n|---|---|---|---|---|\n")
        for slug, m, gen in rows: f.write("| %s.jpg | %s | %s | %s | %s |\n" % (slug, m["title"].replace("|", "/"), m["author"].replace("|", "/"), m["license"], m["source"] or "-"))
    firsts = [r for r in rows if not r[2]] or rows                         # default = first REAL photo if there is one
    first = firsts[0][0] if firsts else ""
    open(os.path.join(WP, "DEFAULT"), "w").write(first + "\n")
    n = len(rows)
    print("\n%d wallpaper(s) available (%d generated); default = %s" % (n, len(generated), first or "none"))
    if n < need:
        print("\nNeed at least %d photos. Drop 3840x2160+ JPEGs into %s named <slug>.jpg (slugs in list.tsv), or any name plus a line in\n"
              "wallpapers/manual.tsv:  slug<TAB>title<TAB>author<TAB>license<TAB>source-url   (public domain / CC0 only), then re-run." % (need, WP)); return 2
    return 0
sys.exit(main())
