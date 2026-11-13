# Wallpapers

No photos are committed: the project was written in an environment without network access, and photos must not be faked or drawn.

    tools/fetch-wallpapers.sh            # downloads, validates (public domain/CC0, >= 3840x2160, SHA-1), converts, pins checksums
    tools/fetch-wallpapers.sh --verify   # re-check files against wallpapers.lock

`scripts/build.sh` runs it automatically and stops if fewer than 8 photos pass.

## If the download fails (offline, rate limit, blocked host)
Drop at least 8 JPEGs (3840x2160 or larger, public domain or CC0, landscapes / sky / mountains / ocean / abstract light) into this folder.
Use the slug names from `list.tsv` (e.g. `glacier-sunset.jpg`, `aurora-atmosphere.jpg`), or any name plus one line per file in `manual.tsv`:

    slug<TAB>title<TAB>author<TAB>license<TAB>source-url

Then run `tools/fetch-wallpapers.sh` again: it writes CREDITS.md and `DEFAULT` (the first available photo in list order, used for the
greeter, lock screen and live session as `/usr/share/backgrounds/aether/default.jpg`).
Set `AETHER_UA="YourName (you@example.org)"` so Wikimedia can identify the downloader.

## Offline builds
`scripts/build.sh` never aborts because of the network: when fewer than 8 real photos can be fetched, `tools/fetch_wallpapers.py` generates a deterministic set of gradient wallpapers (CC0, flagged `generated` in `.meta/` and in `CREDITS.md`) for every missing slug of `list.tsv`. The next online run replaces them with the real photos. `AETHER_WALLPAPER_FALLBACK=never` restores the strict behaviour; `bash tools/fetch-wallpapers.sh --offline` generates without touching the network.
