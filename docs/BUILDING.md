# Building the ISO (archiso stays the engine)
`scripts/build.sh` is the one real build (needs Arch + root). Everything else just gives it an Arch userland:

| Where | Command | Notes |
|---|---|---|
| Arch | `sudo ./scripts/build.sh` | native; adds the repo key to the host keyring |
| Any Linux / macOS | `./scripts/build-container.sh` | Docker or Podman (`ENGINE=podman`); runs `--privileged`; keyring stays in the container |
| Windows 10/11 | `scripts\build-windows.ps1` | Docker Desktop + WSL2; source is copied into the container so NTFS is fine |
| Termux | `scripts/build-termux.sh ssh user@host` or `... github` | Termux can't run mkarchiso (no privileged mounts, ARM CPU); it drives a remote Linux box or GitHub Actions |
| CI | `.github/workflows/build-iso.yml` | manual dispatch, ISO uploaded as artifact |

Set `CALAMARES_AUR_COMMIT` (required), optionally `AETHER_URL`, `AETHER_REPO_URL`. ARM hosts build under x86_64 emulation (slow). Cache volume `aether-cache` keeps the chroot and the signing key: delete it (`docker volume rm aether-cache`) for a clean build and a new key.
