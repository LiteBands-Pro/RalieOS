# Build environment for the Aether OS ISO (archiso stays the ISO engine; this only supplies an Arch userland).
FROM archlinux:base-devel
RUN sed -i 's/^#\?CheckSpace/#CheckSpace/' /etc/pacman.conf \
 && pacman-key --init && pacman-key --populate archlinux \
 && pacman -Syu --noconfirm --needed archiso devtools git python curl jq rsync zip mtools dosfstools squashfs-tools libisoburn imagemagick libarchive gnupg \
 && pacman -Scc --noconfirm
WORKDIR /work
