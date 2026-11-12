# Build the Aether OS ISO from Windows 10/11. Requirements: Docker Desktop with the WSL2 backend (https://docs.docker.com/desktop/setup/install/windows-install/)
# Usage (PowerShell, from the aether-os folder):   powershell -ExecutionPolicy Bypass -File scripts\build-windows.ps1
#   optional: $env:AETHER_URL="https://your.site"; $env:CALAMARES_AUR_COMMIT="<40-hex sha>"
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker Desktop not found. Install it and enable the WSL2 backend." }
docker info *> $null; if ($LASTEXITCODE -ne 0) { throw "Docker is not running. Start Docker Desktop." }
docker build --platform linux/amd64 -t aether-builder -f docker/Dockerfile docker
New-Item -ItemType Directory -Force out | Out-Null
$envArgs = @(); foreach ($v in "AETHER_URL","AETHER_REPO_URL","CALAMARES_AUR_COMMIT") { $val = [Environment]::GetEnvironmentVariable($v); if ($val) { $envArgs += @("-e", "$v=$val") } }
# The source is only READ (copied inside the container to a Linux filesystem), so NTFS permission limits don't matter.
docker run --rm --privileged --platform linux/amd64 @envArgs `
  -v "${PWD}:/src:ro" -v "${PWD}\out:/out" -v aether-cache:/cache `
  aether-builder /src/scripts/container-entrypoint.sh
if ($LASTEXITCODE -ne 0) { throw "Build failed (see log above)." }
Get-ChildItem out\*.iso | Format-Table Name, Length
