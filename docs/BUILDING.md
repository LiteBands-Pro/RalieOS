# Building the ISO (archiso stays the engine)
`scripts/build.sh` is the one real build (needs Arch + root). Everything else just gives it an Arch userland:

| Where | Command | Notes |
|---|---|---|
| Arch | `sudo ./scripts/build.sh` | native; adds the repo key to the host keyring |
| Any Linux / macOS | `./scripts/build-container.sh` | Docker or Podman (`ENGINE=podman`); runs `--privileged`; keyring stays in the container |
| Windows 10/11 | `scripts\build-windows.ps1` | Docker Desktop + WSL2; source is copied into the container so NTFS is fine |
| Termux | `scripts/build-termux.sh ssh user@host` or `... github` | Termux can't run mkarchiso (no privileged mounts, ARM CPU); it drives a remote Linux box or GitHub Actions |
| CI | `.github/workflows/build-iso.yml` | manual dispatch, ISO uploaded as artifact |

`CALAMARES_AUR_COMMIT` is pinned in `pkg/pin.env` (build.sh loads it itself, so `sudo` cannot strip it; an exported value overrides it; `sudo ./scripts/build.sh --refresh-calamares` looks up AUR HEAD and rewrites the pin). Optional: `AETHER_URL`, `AETHER_REPO_URL` (or put them in `pkg/pin.local.env`), `AETHER_SKIP_SIGN=1` (unsigned local repo for headless/test builds), `AETHER_WALLPAPER_FALLBACK=auto|never|always`. Offline or rate-limited wallpaper downloads fall back to a deterministic generated set instead of aborting. ARM hosts build under x86_64 emulation (slow). Cache volume `aether-cache` keeps the chroot and the signing key: delete it (`docker volume rm aether-cache`) for a clean build and a new key.
