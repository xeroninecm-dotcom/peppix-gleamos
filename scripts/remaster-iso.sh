#!/usr/bin/env bash
# PEPPIX + GLEAMOS — Remaster Peppermint live ISO with the PEPPIX overlay
# Produces a bootable hybrid ISO (BIOS + UEFI) using the original Peppermint boot files.
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    exec sudo -E bash "$0" "$@"
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PEPPERMINT_ISO="${PEPPERMINT_ISO:-/home/mvp/Desktop/PeppermintOS-Debian-64.iso}"
PEPPERMINT_ROOT="${PEPPERMINT_ROOT:-/home/mvp/os-build/peppermint-root}"
ISO_MOUNT="${ISO_MOUNT:-/mnt/peppermint}"
OVERLAY="$ROOT/build/overlay"
ROOTFS="$ROOT/build/rootfs"
BUILD="$ROOT/build"
OUT_ISO="${OUT_ISO:-$ROOT/iso/peppix-gleamos-1.0-amd64.iso}"
SQUASH_COMP="${SQUASH_COMP:-zstd}"   # Debian live initrd has libzstd; zstd is much faster than xz on low-end CPUs
SQUASH_LEVEL="${SQUASH_LEVEL:-19}"   # zstd level 19: much smaller ISO, still fast multi-threaded decompression
SQUASH_BLOCK="${SQUASH_BLOCK:-1M}"   # 1 MiB squashfs blocks improve compression ratio

[[ -f "$OVERLAY/etc/os-release" ]] || { echo "ERROR: overlay missing — run prepare-overlay.sh first" >&2; exit 1; }
mkdir -p "$ROOT/iso"

echo "== [1/6] Preparing rootfs copy =="
if [[ ! -d "$ROOTFS" ]]; then
    echo "  copying extracted Peppermint rootfs ($(du -sh "$PEPPERMINT_ROOT" | cut -f1))..."
    cp -a "$PEPPERMINT_ROOT" "$ROOTFS"
else
    echo "  reusing $ROOTFS"
fi

# Fix: remove any dangling symlinks in the rootfs that the overlay will overwrite
# (e.g. xfwm4.xml symlink from original ISO that becomes invalid after overlay copy)
echo "  [1d/6] Clearing dangling symlinks in rootfs"
find -L "$ROOTFS" -type l ! -exec test -e {} \; -delete 2>/dev/null || true

echo "== [2/6] Applying overlay =="
cp -a "$OVERLAY/." "$ROOTFS/"
# make sure ownership is root
chown -R root:root "$ROOTFS/etc/skel" "$ROOTFS/usr/local/bin" 2>/dev/null || true

echo "== [2b/6] Slimming rootfs for a compact ISO (< 2 GB target) =="
bash "$ROOT/scripts/slim-rootfs.sh" "$ROOTFS"

echo "== [3/6] Building squashfs ($SQUASH_COMP level $SQUASH_LEVEL, block $SQUASH_BLOCK) =="
rm -f "$BUILD/filesystem.squashfs"
MKFS_OPTS=(-comp "$SQUASH_COMP" -b "$SQUASH_BLOCK" -noappend -no-progress -processors "$(nproc)")
if [[ "$SQUASH_COMP" == "zstd" ]]; then
    MKFS_OPTS+=(-Xcompression-level "$SQUASH_LEVEL")
fi
time mksquashfs "$ROOTFS" "$BUILD/filesystem.squashfs" "${MKFS_OPTS[@]}"

echo "== [4/6] Assembling ISO tree =="
ISO_TREE="$BUILD/iso-tree"
if [[ ! -d "$ISO_TREE" ]]; then
    mkdir -p "$ISO_TREE"
    cp -a "$ISO_MOUNT/." "$ISO_TREE/"
    chmod -R u+w "$ISO_TREE"
fi
# Locate the root squashfs inside the ISO tree. Layouts differ between Peppermint
# builds: old ISO = live/filesystem.squashfs, Nov-2026 ISO = live/live.squashfs.
SQ_REL="$(cd "$ISO_TREE" && find . -maxdepth 4 -type f -name '*.squashfs' -printf '%P\n' | sort | head -1)"
if [[ -z "$SQ_REL" ]]; then
    echo "ERROR: no *.squashfs found in ISO tree — ISO layout:" >&2
    find "$ISO_TREE" -maxdepth 3 -not -path '*/pool/*' -not -path '*/dists/*' >&2
    exit 1
fi
SQ_DIR="$(dirname "$SQ_REL")"
echo "  replacing $SQ_REL (was $(du -h "$ISO_TREE/$SQ_REL" | cut -f1)) with $(du -h "$BUILD/filesystem.squashfs" | cut -f1)"
rm -f "$ISO_TREE/$SQ_REL"
cp -f "$BUILD/filesystem.squashfs" "$ISO_TREE/$SQ_REL"
# live-boot metadata next to the squashfs (only if the layout uses it)
if [[ -f "$ISO_TREE/$SQ_DIR/filesystem.packages" || -f "$ISO_TREE/$SQ_DIR/filesystem.packages-remove" ]]; then
    echo "  refreshing $SQ_DIR/filesystem.packages..."
    chroot "$ROOTFS" dpkg-query -W -f='${Package}\t${Version}\n' 2>/dev/null | sort > "$ISO_TREE/$SQ_DIR/filesystem.packages" || true
fi
if [[ -f "$ISO_TREE/$SQ_DIR/filesystem.size" ]]; then
    stat -c %s "$BUILD/filesystem.squashfs" > "$ISO_TREE/$SQ_DIR/filesystem.size"
fi
# Branding (only if the layout has .disk/info)
if [[ -d "$ISO_TREE/.disk" ]]; then
    printf 'PEPPIX + GLEAMOS 1.0 - Debian GNU/Linux 13 "Trixie" live amd64 (%s)\n' "$(date -u +%Y%m%d-%H:%M)" > "$ISO_TREE/.disk/info"
fi
if [[ -f "$ISO_TREE/sha512sum.txt" ]]; then
    echo "  regenerating sha512sum.txt (a few minutes on this CPU)..."
    ( cd "$ISO_TREE" && find . -type f ! -path './sha512sum.txt' -print0 | sort -z | xargs -0 -r sha512sum > sha512sum.txt )
fi

# Boot config tweaks (both layouts): mirror kernel logs to serial console so the
# cloud QEMU boot test can observe the boot; harmless on real hardware. Also make
# sure ISOLINUX auto-boots (the Nov-2026 Peppermint isolinux.cfg has no timeout).
for cfg in "$ISO_TREE/boot/grub/grub.cfg" "$ISO_TREE/isolinux/isolinux.cfg"; do
    [[ -f "$cfg" ]] || continue
    if ! grep -q 'console=ttyS0' "$cfg"; then
        sed -i -E 's#(^[[:space:]]*(linux|append)[[:space:]].*(quiet splash).*)$#\1 console=tty0 console=ttyS0,115200#' "$cfg"
    fi
done
if [[ -f "$ISO_TREE/isolinux/isolinux.cfg" ]] && ! grep -qiE '^[[:space:]]*timeout[[:space:]]' "$ISO_TREE/isolinux/isolinux.cfg"; then
    sed -i '1i timeout 100' "$ISO_TREE/isolinux/isolinux.cfg"
fi
# GRUB console (serial) for the menu: optional, only add if grub.cfg exists
if [[ -f "$ISO_TREE/boot/grub/grub.cfg" ]] && ! grep -q 'serial --unit=0' "$ISO_TREE/boot/grub/grub.cfg"; then
    sed -i '1i serial --unit=0 --speed=115200\nterminal_input console serial\nterminal_output console serial' "$ISO_TREE/boot/grub/grub.cfg"
fi

echo "== [5/6] Building bootable hybrid ISO =="
# isohybrid MBR code (432 bytes) taken from the original Peppermint ISO
dd if="$PEPPERMINT_ISO" of="$BUILD/isohdpfx.bin" bs=1 count=432 status=none
rm -f "$OUT_ISO"
time xorriso -as mkisofs \
    -r -J -joliet-long -l -iso-level 3 \
    -isohybrid-mbr "$BUILD/isohdpfx.bin" \
    -partition_offset 16 \
    -c isolinux/boot.cat \
    -b isolinux/isolinux.bin \
        -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot \
    -e boot/grub/efi.img \
        -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus \
    -o "$OUT_ISO" "$ISO_TREE" 2>&1 | tail -15

echo "== [6/6] Verifying ISO =="
ls -lh "$OUT_ISO"
xorriso -indev "$OUT_ISO" -report_el_torito plain 2>/dev/null | grep -E "El Torito (boot img|img path|catalog)" || true
xorriso -indev "$OUT_ISO" -report_system_area plain 2>/dev/null | head -20 || true
echo "ISO-BUILD-DONE: $OUT_ISO"
