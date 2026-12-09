# Wallpapers

Four wallpapers are committed in `bundled/` (`uranus-dither.jpg` = default, `foggy-pines.jpg`, `ralie-brand.jpg`, `ralie-waves.jpg`). They are copied here by the fetcher on every run, installed to
`/usr/share/backgrounds/ralie/`, and `default.jpg` points at `uranus-dither` (greeter, lock screen, desktop, live session). They are the offline fallback:
with them present the build never generates gradient placeholders. To change the default, reorder the lines of `bundled/bundled.tsv`.
At runtime `shell/Wallpaper.qml` falls back to `default.jpg` if the chosen file is missing or unreadable, and to a solid theme color if even that fails.

The Wikimedia Commons photos below are optional extras and are not committed (photos must not be faked or drawn).

    tools/fetch-wallpapers.sh            # downloads, validates (public domain/CC0, >= 3840x2160, SHA-1), converts, pins checksums
    tools/fetch-wallpapers.sh --verify   # re-check files against wallpapers.lock

`scripts/build.sh` runs it automatically; the two bundled wallpapers are always available, so a failed download never stops the build.

## If the download fails (offline, rate limit, blocked host)
Drop at least 8 JPEGs (3840x2160 or larger, public domain or CC0, landscapes / sky / mountains / ocean / abstract light) into this folder.
Use the slug names from `list.tsv` (e.g. `glacier-sunset.jpg`, `aurora-atmosphere.jpg`), or any name plus one line per file in `manual.tsv`:

    slug<TAB>title<TAB>author<TAB>license<TAB>source-url

Then run `tools/fetch-wallpapers.sh` again: it writes CREDITS.md and `DEFAULT` (the first available photo in list order, used for the
greeter, lock screen and live session as `/usr/share/backgrounds/ralie/default.jpg`).
Set `RALIE_UA="YourName (you@example.org)"` so Wikimedia can identify the downloader.

## Offline builds
`scripts/build.sh` never aborts because of the network: when fewer than 8 real photos can be fetched, `tools/fetch_wallpapers.py` generates a deterministic set of gradient wallpapers (CC0, flagged `generated` in `.meta/` and in `CREDITS.md`) for every missing slug of `list.tsv`. The next online run replaces them with the real photos. `RALIE_WALLPAPER_FALLBACK=never` restores the strict behaviour; `bash tools/fetch-wallpapers.sh --offline` generates without touching the network.
