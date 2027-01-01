#!/usr/bin/env bash
# PEPPIX + GLEAMOS — ISO slimming pass (runs on the extracted rootfs before mksquashfs).
# Goal: cut the squashfs/ISO below 2 GB while keeping every runtime/hardware feature:
#   - dedupe Peppermint's 7 Tela-circle icon theme variants (symlink -> one canonical copy)
#   - drop docs/man/help/lintian, non-English translations, APT caches, logs/tmp
#   - drop non-x86 firmware (Qualcomm ARM SoC qcom/, Netronome SmartNIC netronome/)
#   - drop pocketsphinx speech model (unused by the desktop)
# Hardware support for x86 PCs (GPU, Wi-Fi, Ethernet, Bluetooth, audio, cameras) is untouched.
set -euo pipefail

ROOTFS="${1:-}"
if [[ -z "$ROOTFS" || ! -d "$ROOTFS" ]]; then
    echo "Usage: $0 <rootfs-dir>" >&2
    exit 1
fi
if [[ "${EUID}" -ne 0 ]]; then
    exec sudo -E bash "$0" "$@"
fi
ROOTFS="$(cd "$ROOTFS" && pwd)"
if [[ "$ROOTFS" == "/" ]]; then
    echo "Refusing to slim the host root filesystem" >&2
    exit 1
fi

before="$(du -s --apparent-size -BM "$ROOTFS" | cut -f1)"
echo "== [slim] rootfs apparent size before: ${before} =="

# Ensure peplive user exists for Live autologin (Prompt 17)
# This user is the auto-login target; must exist in the ISO squashfs.
if ! id -u peplive >/dev/null 2>&1; then
    # Use adduser if available; fall back to useradd with manual passwd patch
    if command -v adduser >/dev/null 2>&1; then
        adduser -s /bin/bash -G sudo,users --disabled-password --shell /bin/bash peplive 2>/dev/null || true
    else
        useradd -M -s /bin/bash -G sudo peplive 2>/dev/null || true
        [ -d /home/peplive ] || mkdir -p /home/peplive
        # Patch passwd to add entry with empty password (no prompt at login)
        if [ -f "$ROOTFS/etc/passwd" ]; then
            grep -q '^peplive:' "$ROOTFS/etc/passwd" || \
            printf 'peplive:x:1000:1000:PEPPIX user,,,:/home/peplive:/bin/bash\n' >> "$ROOTFS/etc/passwd" 2>/dev/null || true
        fi
    fi
    [ -d /home/peplive ] || mkdir -p /home/peplive
fi

# 1. Icon themes: Tela-circle ships 7 color variants (each ~50 MB of SVG/PNG files).
#    Keep one canonical variant and symlink all other variants to it, so every
#    theme name still resolves while only one copy is stored in the squashfs.
ICONS="$ROOTFS/usr/share/icons"
if [[ -d "$ICONS" ]]; then
    shopt -s nullglob
    tela=("$ICONS"/Tela-circle*)
    shopt -u nullglob
    if (( ${#tela[@]} > 1 )); then
        canon="$ICONS/Tela-circle"
        if [[ ! -d "$canon" ]]; then canon="${tela[0]}"; fi
        cbase="$(basename "$canon")"
        removed=0
        for d in "${tela[@]}"; do
            [[ "$d" == "$canon" ]] && continue
            [[ -d "$d" && ! -L "$d" ]] || continue
            rm -rf "$d"
            ln -s "$cbase" "$d"
            removed=$((removed + 1))
        done
        echo "  [slim] Tela-circle: kept ${cbase}, symlinked ${removed} duplicate variant(s)"
    fi
fi

# 2. Documentation, man pages, help, lintian — not needed at runtime.
for d in usr/share/doc usr/share/man usr/share/info usr/share/gtk-doc usr/share/lintian usr/share/help; do
    p="$ROOTFS/$d"
    if [[ -d "$p" ]]; then
        find "$p" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
    fi
done
echo "  [slim] removed docs/man/info/help/lintian content"

# 3. Translations: keep English + C/POSIX, drop the rest (~330 MB uncompressed).
LOC="$ROOTFS/usr/share/locale"
if [[ -d "$LOC" ]]; then
    kept=0
    removed=0
    while IFS= read -r -d '' d; do
        base="$(basename "$d")"
        case "$base" in
            en|en_*|C|POSIX) kept=$((kept + 1)) ;;
            *) rm -rf "$d"; removed=$((removed + 1)) ;;
        esac
    done < <(find "$LOC" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null)
    echo "  [slim] locales: kept ${kept} (en/C/POSIX), removed ${removed}"
fi

# 4. APT caches/lists + logs/tmp (regenerated on demand; ~250 MB when present).
rm -rf "$ROOTFS"/var/lib/apt/lists/* 2>/dev/null || true
rm -rf "$ROOTFS"/var/cache/apt/archives/*.deb \
       "$ROOTFS"/var/cache/apt/archives/partial/* \
       "$ROOTFS"/var/cache/apt/*.bin \
       "$ROOTFS"/var/cache/apt/*.pkgcache.bin 2>/dev/null || true
rm -rf "$ROOTFS"/var/cache/debconf/*-old \
       "$ROOTFS"/var/cache/man/* \
       "$ROOTFS"/var/log/* \
       "$ROOTFS"/tmp/* \
       "$ROOTFS"/var/tmp/* 2>/dev/null || true
echo "  [slim] cleaned APT lists/caches, logs and tmp"

# 4b. Minimal-RAM desktop: keep Xfce/GNOME-only autostart helpers out of the
#     Cutefish session. cutefish-session honours OnlyShowIn/NotShowIn; adding
#     NotShowIn=Cutefish prevents duplicate X11/Xfce daemons (xfsettingsd,
#     xfce4-power-manager, xfce4-notifyd, xfce4-clipman, nm-applet, pulseaudio,
#     etc.) from starting under Cutefish and wasting RAM. They still start
#     normally in the Xfce fallback session (which sets XDG_CURRENT_DESKTOP=XFCE).
AUTOSTART="$ROOTFS/etc/xdg/autostart"
if [[ -d "$AUTOSTART" ]]; then
    filtered=0
    for unit in nm-applet.desktop print-applet.desktop pulseaudio.desktop \
        xfce4-clipman-plugin-autostart.desktop xfce4-notifyd.desktop \
        xfce4-power-manager.desktop xfsettingsd.desktop xiccd.desktop \
        polkit-mate-authentication-agent-1.desktop \
        org.gnome.SettingsDaemon.DiskUtilityNotify.desktop \
        xdg-user-dirs-kde.desktop xfce4-screensaver.desktop; do
        f="$AUTOSTART/$unit"
        [[ -f "$f" ]] || continue
        if grep -q '^NotShowIn=' "$f"; then
            if ! grep -q '^NotShowIn=.*Cutefish' "$f"; then
                if grep -q '^NotShowIn=.*;$' "$f"; then
                    sed -i 's/^\(NotShowIn=.*\)$/\1Cutefish;/' "$f"
                else
                    sed -i 's/^\(NotShowIn=.*\)$/\1;Cutefish;/' "$f"
                fi
                filtered=$((filtered + 1))
            fi
        else
            sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNotShowIn=Cutefish;/' "$f"
            filtered=$((filtered + 1))
        fi
    done
    echo "  [slim] Cutefish autostart filter: excluded ${filtered} Xfce/X11 helper(s) from Cutefish session"
fi

# 4c. Socket-activate CUPS so cupsd does not stay resident at idle (~15-25 MB):
#     cups.socket stays enabled and starts cupsd on demand when printing.
for wants in "$ROOTFS"/etc/systemd/system/*.wants; do
    [[ -d "$wants" ]] || continue
    rm -f "$wants/cups.service" "$wants/cups.path"
done
echo "  [slim] printing is socket-activated (cups.socket kept, cups.service/path autostart removed)"

# 5. Firmware that is useless on x86_64 PCs: Qualcomm ARM SoC firmware (qcom/)
#    and Netronome enterprise SmartNIC firmware (netronome/). All x86 hardware
#    (Intel/AMD GPU, Wi-Fi, Ethernet, Bluetooth, audio, cameras) stays intact.
for fw in qcom netronome; do
    if [[ -d "$ROOTFS/usr/lib/firmware/$fw" ]]; then
        rm -rf "$ROOTFS/usr/lib/firmware/$fw"
        echo "  [slim] removed non-x86 firmware: usr/lib/firmware/$fw"
    fi
done

# 6. Speech-recognition acoustic model (pocketsphinx) — not used by the desktop.
if [[ -d "$ROOTFS/usr/share/pocketsphinx" ]]; then
    rm -rf "$ROOTFS/usr/share/pocketsphinx"
    echo "  [slim] removed usr/share/pocketsphinx (optional speech model)"
fi

after="$(du -s --apparent-size -BM "$ROOTFS" | cut -f1)"
echo "== [slim] rootfs apparent size after:  ${after} (was ${before}) =="
