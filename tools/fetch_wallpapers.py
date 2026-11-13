#!/usr/bin/env python3
"""Fetch and validate the wallpaper set from Wikimedia Commons (see wallpapers/list.tsv).
For every entry it asks the Commons API for license, author, size and SHA-1, REFUSES anything that is not
public domain / CC0 or is smaller than 3840x2160, downloads, verifies the SHA-1 against the API, converts to an exact
3840x2160 JPEG, pins a SHA-256 in wallpapers/wallpapers.lock, and (re)writes wallpapers/CREDITS.md from the live metadata.
  --mock DIR   offline test mode: DIR/<slug>.json = API reply, DIR/<slug>.src = the 'downloaded' file
  --verify     only check existing files against wallpapers.lock
Exit codes: 0 ok (>= 8 photos), 2 fewer than 8 photos available."""
import argparse, hashlib, html, json, os, re, shutil, subprocess, sys, time, urllib.parse, urllib.request
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); WP = os.path.join(ROOT, "wallpapers")
API = "https://commons.wikimedia.org/w/api.php"
UA = os.environ.get("AETHER_UA", "AetherOS-wallpaper-fetch/1.0 (build script; set AETHER_UA to include your contact)")
OK_LICENSE = re.compile(r"^(public domain|pd([ -]|$)|cc0|cc 0|no restrictions|u\.?s\.? government work)", re.I)
MIN_W, MIN_H, NEED = 3840, 2160, 8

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
def api_info(slug, title, mock):
    if mock: j = json.load(open(os.path.join(mock, slug + ".json")))
    else:
        q = urllib.parse.urlencode({"action": "query", "format": "json", "prop": "imageinfo", "iiprop": "url|size|sha1|extmetadata", "titles": "File:" + title})
        j = json.load(urllib.request.urlopen(urllib.request.Request(API + "?" + q, headers={"User-Agent": UA}), timeout=30))
    page = next(iter(j["query"]["pages"].values()))
    if "imageinfo" not in page: raise RuntimeError("file not found on Commons")
    return page["imageinfo"][0]
def download(slug, url, dest, mock):
    if mock: shutil.copy(os.path.join(mock, slug + ".src"), dest); return
    for i in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": UA}), timeout=120) as r, open(dest, "wb") as f: shutil.copyfileobj(r, f)
            return
        except Exception as e:
            if i == 2: raise
            time.sleep(4 * (i + 1))
def convert(src, dst):
    exe = shutil.which("magick") or shutil.which("convert")
    if not exe: raise RuntimeError("ImageMagick (convert/magick) is required")
    cmd = ([exe] if exe.endswith("magick") else [exe]) + [src, "-auto-orient", "-resize", "%dx%d^" % (MIN_W, MIN_H), "-gravity", "center", "-extent", "%dx%d" % (MIN_W, MIN_H), "-strip", "-interlace", "Plane", "-quality", "88", dst]
    subprocess.run(cmd, check=True)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--mock"); ap.add_argument("--verify", action="store_true"); a = ap.parse_args()
    os.makedirs(os.path.join(WP, ".meta"), exist_ok=True); lock = lock_read(); rows = []; ok = 0
    if a.verify:
        bad = [n for n, h in lock.items() if not os.path.exists(os.path.join(WP, n)) or sha(os.path.join(WP, n), "sha256") != h]
        print("verify:", "OK, %d file(s)" % len(lock) if not bad else "MISMATCH %s" % bad); return 1 if bad else 0
    for slug, title, cat in entries():
        dst = os.path.join(WP, slug + ".jpg"); meta_p = os.path.join(WP, ".meta", slug + ".json")
        try:
            if os.path.exists(dst) and os.path.exists(meta_p) and lock.get(slug + ".jpg") == sha(dst, "sha256"):
                m = json.load(open(meta_p)); print("  keep   %-28s (checksum matches lock)" % slug)
            else:
                info = api_info(slug, title, a.mock); ext = info.get("extmetadata", {})
                lic = clean(ext.get("LicenseShortName", {}).get("value", ""))
                if not OK_LICENSE.search(lic): print("  SKIP   %-28s license '%s' is not public domain/CC0" % (slug, lic)); continue
                if info["width"] < MIN_W or info["height"] < MIN_H: print("  SKIP   %-28s %dx%d is below %dx%d" % (slug, info["width"], info["height"], MIN_W, MIN_H)); continue
                tmp = dst + ".src"; download(slug, info["url"], tmp, a.mock)
                if sha(tmp, "sha1") != info["sha1"]: os.remove(tmp); print("  FAIL   %-28s sha1 mismatch against Commons" % slug); continue
                convert(tmp, dst); os.remove(tmp); lock[slug + ".jpg"] = sha(dst, "sha256")
                m = {"title": title, "author": clean(ext.get("Artist", {}).get("value", "")) or "see source page", "license": lic,
                     "license_url": clean(ext.get("LicenseUrl", {}).get("value", "")), "source": info.get("descriptionurl", ""),
                     "orig": "%dx%d" % (info["width"], info["height"]), "orig_sha1": info["sha1"], "category": cat}
                json.dump(m, open(meta_p, "w"), indent=1); print("  ok     %-28s %s  %s" % (slug, m["orig"], lic)); time.sleep(0 if a.mock else 1)
            rows.append((slug, m)); ok += 1
        except Exception as e: print("  FAIL   %-28s %s" % (slug, e))
    manual = os.path.join(WP, "manual.tsv")           # user-supplied photos: slug<TAB>title<TAB>author<TAB>license<TAB>source url
    if os.path.exists(manual):
        for l in open(manual):
            p = l.rstrip("\n").split("\t")
            if len(p) >= 5 and not l.startswith("#") and os.path.exists(os.path.join(WP, p[0] + ".jpg")):
                rows.append((p[0], {"title": p[1], "author": p[2], "license": p[3], "source": p[4], "license_url": "", "orig": "manual", "category": "manual"})); ok += 1
                lock.setdefault(p[0] + ".jpg", sha(os.path.join(WP, p[0] + ".jpg"), "sha256"))
    lock_write(lock)
    with open(os.path.join(WP, "CREDITS.md"), "w") as f:
        f.write("# Wallpaper credits\n\nGenerated by `tools/fetch-wallpapers.sh` from live Wikimedia Commons metadata. Only public-domain / CC0 works are accepted.\n"
                "Files are center-cropped and resized to 3840x2160; otherwise unmodified.\n\n| File | Title | Author | License | Source |\n|---|---|---|---|---|\n")
        for slug, m in rows: f.write("| %s.jpg | %s | %s | %s | %s |\n" % (slug, m["title"].replace("|", "/"), m["author"].replace("|", "/"), m["license"], m["source"]))
    first = rows[0][0] if rows else ""
    open(os.path.join(WP, "DEFAULT"), "w").write(first + "\n")
    print("\n%d photo(s) available; default = %s" % (ok, first or "none"))
    if ok < NEED:
        print("\nNeed at least %d photos. Drop 3840x2160+ JPEGs into %s named <slug>.jpg (slugs in list.tsv), or any name plus a line in\n"
              "wallpapers/manual.tsv:  slug<TAB>title<TAB>author<TAB>license<TAB>source-url   (public domain / CC0 only), then re-run." % (NEED, WP)); return 2
    return 0
sys.exit(main())
