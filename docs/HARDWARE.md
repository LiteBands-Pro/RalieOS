# Phase 11 - real-hardware checklist (tick per machine)
Run `./scripts/hwcheck.sh` first, then confirm by hand:
- [ ] Boots UEFI and BIOS (legacy) from USB; Secure Boot off documented
- [ ] Wi-Fi: scan, connect WPA2/WPA3 from Panel > Network; Ethernet; hotspot
- [ ] Bluetooth: pair headphones + mouse; audio profile switches (A2DP); keyboard PIN pairing needs a pairing agent (see README caveats)
- [ ] Audio: speakers, headphone jack auto-switch, mic, HDMI/DP audio; volume keys
- [ ] Touchpad: tap, two-finger scroll, 3/4-finger gestures; disable-while-typing
- [ ] Fingerprint: `fprintd-enroll`, unlock lock screen with finger
- [ ] Webcam preview in Brave; camera kill switch; privacy dots appear for mic/cam/screen share
- [ ] Printer: USB (ipp-usb) and network IPP-everywhere print a test page
- [ ] HiDPI + fractional scaling 125/150/200 on laptop panel and an external monitor
- [ ] Multi-monitor: hotplug, mirrored/extended (Settings > Hardware > Displays), unplug rescue
- [ ] Brightness keys, lid close/open, suspend/resume, lock on resume
- [ ] Battery: `ralie-power battery` on unplug (check `powertop` idle watts), PPD profiles switch
- [ ] NVIDIA (Turing+): Settings > Hardware > Install NVIDIA driver, reboot, Hyprland starts; hybrid laptop sanity
- [ ] fwupd: `fwupdmgr get-updates`
- [ ] Snapshot: update, break something, GRUB "Restore previous state", `ralie-restore`
- [ ] Idle measurements: RAM <= 1200 MB (docs/RAM.md), boot < 15 s (SSD), idle CPU < 1%

## Installer and display notes (real hardware)
- **Installer launch:** use the "Install Ralie OS" entry or `ralie-install` (never plain `sudo calamares`: root has no display variables). It runs Calamares through pkexec (polkit action `org.ralie.install`), hands root the Wayland/X11 session and, for XWayland, grants `xhost +si:localuser:root` while it runs. From a terminal as root use `sudo ralie-install`; it finds the session socket itself.
- **`copytoram` / booting from a disk partition / custom `archisobasedir`:** `ralie-install` locates the live image (`/run/archiso/copytoram/airootfs.sfs`, then `bootmnt/<archisobasedir>/x86_64`, then a bounded `find` under `/run/archiso`, `.sfs` or `.erofs`) and rewrites `source`/`sourcefs` in `/etc/calamares/modules/unpackfs.conf` before starting Calamares. Launching `calamares` directly skips this step.
- **Analog VGA / no EDID** (`hyprctl monitors` shows `physical size (mm): 0x0`, 1024x768): uncomment the `monitorv2` (or modeline) template for `VGA-1` in `~/.config/hypr/hyprland.conf`/`config/hypr/hyprland.conf` and `hyprctl reload`. The templates have not been tested on hardware.
- **Quickshell exits after a monitor/scale change:** `ralie-shell-guard` (started by Hyprland) restarts the Caelestia shell within a few seconds (max 5 restarts per minute, then a one-minute pause). Log: `journalctl -t ralie-shell-guard`.
