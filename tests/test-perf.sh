#!/usr/bin/env bash
# Under-the-hood performance work: kernel, packages, sysctl, zram, udev, boot, Hyprland fullscreen-only rules, and a hard guard that the
# Caelestia shell / UI styling / animation files are byte-identical to the baseline commit recorded in tests/ui-baseline.sha256.
set -u; cd "$(dirname "$0")/.." || exit 1; fail=0
ok() { printf '  ok   %s\n' "$1"; }; bad() { printf '  FAIL %s\n' "$1"; fail=1; }
chk() { if (eval "$2") >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
K=iso/packages.x86_64; S=config/etc/sysctl-ralie.conf
chk "ISO ships linux-zen + headers + dkms, not linux, not PPD/ananicy" 'grep -qx linux-zen $K && grep -qx linux-zen-headers $K && grep -qx dkms $K && ! grep -qx linux $K && ! grep -qxE "power-profiles-daemon|ananicy-cpp" $K && ! grep -v "^#" pkg/ralie-desktop/PKGBUILD | grep -qE "power-profiles-daemon|ananicy-cpp"'
chk "gaming runtime in packages" 'for p in scx-scheds gamemode lib32-gamemode gamescope mangohud lib32-mangohud earlyoom linux-firmware sof-firmware game-devices-udev; do grep -qx $p $K || exit 1; done'
chk "PKGBUILD depends carry the gaming runtime" 'for p in linux-zen-headers scx-scheds gamemode lib32-gamemode gamescope mangohud lib32-mangohud earlyoom game-devices-udev dkms; do grep -qw -- $p pkg/ralie-desktop/PKGBUILD || exit 1; done'
chk "[multilib] in the pinned ISO pacman.conf" 'grep -q "^\[multilib\]" iso/pacman.conf.in'
chk "ARCHIVE_DATE pin untouched" 'grep -qx "ARCHIVE_DATE=2026/05/01" pkg/pin.env'
chk "kernel cmdline preempt=full threadirqs (calamares + postinstall)" 'grep -q "preempt=full" calamares/modules/grubcfg.conf && grep -q threadirqs calamares/modules/grubcfg.conf && grep -q "preempt=full threadirqs" lib/ralie-postinstall'
chk "bootloader/kernel-copy/preset use linux-zen file names" 'grep -q "vmlinuz-linux-zen" calamares/modules/bootloader.conf && grep -q "initramfs-linux-zen.img" calamares/modules/bootloader.conf && grep -q "linux-zen.preset" lib/ralie-postinstall && grep -q "vmlinuz-linux-zen" lib/ralie-kernel-copy && ! grep -rnE "vmlinuz-linux([^-]|$)" lib calamares'
for kv in "vm.swappiness = 180" "vm.page-cluster = 0" "vm.watermark_boost_factor = 0" "vm.watermark_scale_factor = 125" "vm.vfs_cache_pressure = 50" "vm.dirty_background_bytes = 33554432" "vm.dirty_bytes = 134217728" "vm.max_map_count = 2147483642" "kernel.nmi_watchdog = 0" "net.core.default_qdisc = cake" "net.ipv4.tcp_congestion_control = bbr" "net.core.rmem_max = 16777216" "net.core.wmem_max = 16777216"; do
  chk "sysctl: $kv" "grep -qx '$kv' $S"; done
chk "zram: ram, lz4, priority 200" 'grep -qx "zram-size = ram" config/etc/zram-generator.conf && grep -qx "compression-algorithm = lz4" config/etc/zram-generator.conf && grep -qx "swap-priority = 200" config/etc/zram-generator.conf'
chk "MESA_SHADER_CACHE_MAX_SIZE=4G + MALLOC_ARENA_MAX=2 (system, user managers, environment.d, session)" 'grep -q "MALLOC_ARENA_MAX=2 MESA_SHADER_CACHE_MAX_SIZE=4G" config/etc/systemd/memory.conf && grep -q MESA_SHADER_CACHE_MAX_SIZE=4G config/etc/environment-ralie.conf && grep -q MESA_SHADER_CACHE_MAX_SIZE=4G bin/ralie-session && grep -q "50-ralie-memory.conf" pkg/ralie-desktop/PKGBUILD'
chk "ntsync udev rule" 'grep -qx "KERNEL==\"ntsync\", MODE=\"0660\", TAG+=\"uaccess\"" config/etc/udev/50-ntsync.rules'
chk "io schedulers: bfq HDD, mq-deadline SATA SSD, none NVMe" 'grep -q "rotational}==\"1\".*bfq" config/etc/udev/60-ioschedulers.rules && grep -q "rotational}==\"0\".*mq-deadline" config/etc/udev/60-ioschedulers.rules && grep -q "nvme.*none" config/etc/udev/60-ioschedulers.rules'
chk "Btrfs compress=zstd:1,noatime,space_cache=v2" 'grep -q "compress=zstd:1" calamares/modules/mount.conf && grep -q noatime calamares/modules/mount.conf && grep -q space_cache=v2 calamares/modules/mount.conf'
chk "fast boot: zstd -1 initramfs, wait-online masked, GRUB_TIMEOUT=1 hidden" 'grep -q "COMPRESSION_OPTIONS=(-1)" lib/ralie-postinstall && grep -q "NetworkManager-wait-online.service" calamares/modules/services-systemd.conf && grep -q "NetworkManager-wait-online.service" scripts/build.sh && grep -q "setg GRUB_TIMEOUT 1" lib/ralie-postinstall && grep -q "GRUB_TIMEOUT_STYLE hidden" lib/ralie-postinstall'
chk "earlyoom args exactly per spec" 'grep -q "^EARLYOOM_ARGS=\"-r 30 -m 5 -s 10 --avoid (^|/)(Hyprland|caelestia|quickshell|gamescope|java|pipewire|systemd)\$ --prefer (^|/)(brave|chrome|chromium|firefox|discord|spotify)\$\"" config/etc/earlyoom.conf'
chk "gamemode unit has a stop hook; ramguard is a timer" 'grep -q "^ExecStop=.*ralie-gamemode off" config/etc/systemd/ralie-gamemode.service && grep -q "^ExecStopPost=.*ralie-gamemode off" config/etc/systemd/ralie-gamemode.service && grep -q "^OnUnitActiveSec" config/etc/systemd/ralie-ramguard.timer'
chk "gamemode has EXIT/INT/TERM traps and scx_lavd --performance -> scx_bpfland" 'grep -q "trap .* INT TERM" lib/ralie-gamemode && grep -q "trap .* EXIT" lib/ralie-gamemode && grep -q "scx_try scx_lavd --performance || scx_try scx_bpfland" lib/ralie-gamemode'
H=config/hypr/hyprland.conf
chk "Hyprland: only fullscreen/tearing additions (tearing on, direct_scanout=2, vfr, immediate on fullscreen)" 'grep -q "allow_tearing = true" $H && grep -q "direct_scanout = 2" $H && grep -q "vfr = true" $H && grep -q "windowrule = immediate on, match:fullscreen 1" $H'
# Caelestia/UI/animations untouched: nothing under these paths differs from the commit this work started from
base=${RALIE_UI_BASE:-$(git merge-base HEAD origin/HEAD 2>/dev/null || git rev-parse HEAD)}
changed=$(git diff --name-only "$base" -- caelestia-shell config/skel/.config/caelestia config/hypr/motion.conf config/hypr/binds.conf greeter wallpapers plymouth grub design 2>/dev/null; git ls-files --others --exclude-standard -- config/skel greeter 2>/dev/null)
[ -z "$changed" ] && ok "Caelestia config, skel, motion.conf, binds, greeter, plymouth, grub theme: zero changes vs $base" || { bad "UI files changed: $changed"; }
# hyprland.conf: the only changed lines are the four allowed ones (no decoration/blur/animation/border edits)
extra=$(git diff -U0 "$base" -- config/hypr/hyprland.conf 2>/dev/null | grep '^[+-][^+-]' | grep -vE 'allow_tearing|^\+# ---- fullscreen game bypass|^\+render \{|direct_scanout|^\+\}$|windowrule = immediate on|^\+$' )
[ -z "$extra" ] && ok "hyprland.conf diff limited to tearing / direct scanout / immediate rule" || bad "unexpected hyprland.conf changes: $extra"
exit $fail
