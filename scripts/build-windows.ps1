# Build the Aether OS ISO from Windows 10/11. Requirements: Docker Desktop with the WSL2 backend (https://docs.docker.com/desktop/setup/install/windows-install/)
# Usage (PowerShell, from the aether-os folder):   powershell -ExecutionPolicy Bypass -File scripts\build-windows.ps1
#   optional: $env:AETHER_URL="https://your.site"; $env:CALAMARES_AUR_COMMIT="<40-hex sha>"
#   test the ISO in QEMU after the build:   ... -File scripts\build-windows.ps1 -Qemu          (only boot an existing ISO: add -SkipBuild; BIOS: -Mode bios)
param([switch]$Qemu, [switch]$SkipBuild, [string]$Iso = "", [ValidateSet("uefi","bios")][string]$Mode = "uefi")
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
if (-not $SkipBuild) {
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
}


# ---- QEMU test run (optional) ---------------------------------------------------------------------------------------------------------------
if ($Qemu -or $SkipBuild) {
  $qemuExe = (Get-Command qemu-system-x86_64 -ErrorAction SilentlyContinue).Source
  if (-not $qemuExe) { $qemuExe = Join-Path $env:ProgramFiles "qemu\qemu-system-x86_64.exe" }
  if (-not (Test-Path $qemuExe)) { throw "QEMU not found. Install it from https://qemu.weilnetz.de/w64/ (or: winget install SoftwareFreedomConservancy.QEMU)." }
  $qemuDir = Split-Path $qemuExe
  if (-not $Iso) { $newest = Get-ChildItem out\aether-*.iso -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($newest) { $Iso = $newest.FullName } }
  if (-not $Iso -or -not (Test-Path $Iso)) { throw "No ISO found. Build one first, or pass -Iso <path>." }

  # a real virtual disk is REQUIRED: without it the live system only has the ~1 GB RAM cowspace and installs fail with "Not enough disk space"
  $disk = Join-Path $PWD "aether-disk.qcow2"
  if (-not (Test-Path $disk)) { Write-Host "==> creating 30 GB dynamic disk $disk"; & (Join-Path $qemuDir "qemu-img.exe") create -f qcow2 $disk 30G | Out-Null }

  # acceleration: WHPX (Windows Hypervisor Platform) if it really starts, otherwise multi-threaded TCG
  $accel = @("-accel", "tcg,thread=multi", "-cpu", "qemu64")
  if ((& $qemuExe -accel help 2>&1 | Out-String) -match "whpx") {
    $probe = Start-Process $qemuExe -ArgumentList @("-M","none","-accel","whpx,kernel-irqchip=off","-display","none","-S") -PassThru -WindowStyle Hidden
    if ($probe.WaitForExit(3000)) { Write-Host "==> WHPX not available (enable 'Windows Hypervisor Platform' in Windows Features): using TCG (slow)" }
    else { $probe.Kill(); $accel = @("-accel", "whpx,kernel-irqchip=off", "-cpu", "qemu64"); Write-Host "==> using WHPX acceleration" }
  }

  # display: plain virtio VGA with NO OpenGL option: the GL display path fails on Windows hosts ("GtkGLArea console lacks DMABUF support", corrupted screen)
  $qargs = @($accel + @("-smp","4","-m","4G","-vga","virtio","-display","gtk",
    "-device","qemu-xhci","-device","usb-tablet","-nic","user,model=virtio-net-pci",
    "-drive","file=$disk,if=virtio,format=qcow2","-boot","order=dc","-cdrom",$Iso))
  if ($Mode -eq "uefi") {
    $code = Join-Path $qemuDir "share\edk2-x86_64-code.fd"; $varsSrc = Join-Path $qemuDir "share\edk2-i386-vars.fd"
    if (-not (Test-Path $code)) { throw "UEFI firmware not found in $qemuDir\share. Use -Mode bios or reinstall QEMU." }
    $qargs += @("-drive", "if=pflash,format=raw,readonly=on,file=$code")
    if (Test-Path $varsSrc) {   # writable NVRAM copy: the installed system's boot entry survives reboots
      $nv = Join-Path $PWD "aether-disk.OVMF_VARS.fd"; if (-not (Test-Path $nv)) { Copy-Item $varsSrc $nv }
      $qargs += @("-drive", "if=pflash,format=raw,file=$nv")
    }
  }
  Write-Host "==> $qemuExe $($qargs -join ' ')"
  & $qemuExe @qargs
}
