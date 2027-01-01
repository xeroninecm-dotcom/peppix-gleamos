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

# Live user `peplive` — create it *inside the ISO rootfs* (never on the build host).
# A static user guarantees serial-console/LightDM login even if a live-config
# component fails; live-config's user-setup skips user creation when peplive
# already exists in /etc/passwd.
if [[ -f "$ROOTFS/etc/passwd" ]]; then
    if ! grep -q '^peplive:' "$ROOTFS/etc/passwd"; then
        # Make sure the autologin group exists in the rootfs first.
        if ! grep -q '^autologin:' "$ROOTFS/etc/group" 2>/dev/null; then
            if [[ -x "$ROOTFS/usr/sbin/groupadd" ]]; then
                chroot "$ROOTFS" groupadd -r autologin 2>/dev/null || true
            fi
            if ! grep -q '^autologin:' "$ROOTFS/etc/group" 2>/dev/null; then
                printf 'autologin:x:997:\n' >> "$ROOTFS/etc/group"
                printf 'autologin:!::\n' >> "$ROOTFS/etc/gshadow" 2>/dev/null || true
            fi
        fi
        _pep_groups=""
        for _g in sudo users autologin; do
            if grep -q "^${_g}:" "$ROOTFS/etc/group" 2>/dev/null; then
                _pep_groups="${_pep_groups:+${_pep_groups},}${_g}"
            fi
        done
        if [[ -x "$ROOTFS/usr/sbin/useradd" ]]; then
            if [[ -n "$_pep_groups" ]]; then
                chroot "$ROOTFS" useradd -m -s /bin/bash -G "$_pep_groups" peplive >/dev/null 2>&1 || true
            else
                chroot "$ROOTFS" useradd -m -s /bin/bash peplive >/dev/null 2>&1 || true
            fi
        fi
        # Last-resort fallback if chroot/useradd failed: append passwd/group/shadow records.
        if ! grep -q '^peplive:' "$ROOTFS/etc/passwd"; then
            _uid=1000
            while awk -F: -v u="$_uid" '$3 == u { found=1 } END { exit !found }' "$ROOTFS/etc/passwd"; do
                _uid=$((_uid + 1))
            done
            _gid="$(awk -F: '$1 == "users" { print $3; exit }' "$ROOTFS/etc/group" 2>/dev/null || true)"
            _gid="${_gid:-$_uid}"
            grep -q "^users:" "$ROOTFS/etc/group" 2>/dev/null || printf 'users:x:%s:\n' "$_gid" >> "$ROOTFS/etc/group"
            printf 'peplive:x:%s:%s:PEPPIX Live User,,,:/home/peplive:/bin/bash\n' "$_uid" "$_gid" >> "$ROOTFS/etc/passwd"
            grep -q '^peplive:' "$ROOTFS/etc/shadow" 2>/dev/null || \
                printf 'peplive::20516:0:99999:7:::\n' >> "$ROOTFS/etc/shadow"
            grep -q '^peplive:' "$ROOTFS/etc/gshadow" 2>/dev/null || \
                printf 'peplive:!::\n' >> "$ROOTFS/etc/gshadow"
            for _g in sudo users autologin; do
                [[ -f "$ROOTFS/etc/group" ]] || continue
                awk -F: -v g="$_g" -v u="peplive" 'BEGIN{OFS=":"} $1==g { if ($4=="") $4=u; else if (index(","$4",", ","u",")==0) $4=$4","u } {print}' \
                    "$ROOTFS/etc/group" > "$ROOTFS/etc/group.tmp" && mv "$ROOTFS/etc/group.tmp" "$ROOTFS/etc/group"
            done
            chown -R "${_uid}:${_gid}" "$ROOTFS/home/peplive" 2>/dev/null || true
        fi
    fi
    # Populate/refresh the live user's home from /etc/skel (no-glass defaults etc.).
    _pep_pw="$(awk -F: '$1 == "peplive" { print $3 ":" $4; exit }' "$ROOTFS/etc/passwd")"
    _pep_uid="${_pep_pw%%:*}"
    _pep_gid="${_pep_pw##*:}"
    if [[ -n "$_pep_uid" && -n "$_pep_gid" ]]; then
        mkdir -p "$ROOTFS/home/peplive"
        if [[ -d "$ROOTFS/etc/skel" ]]; then
            cp -an "$ROOTFS/etc/skel/." "$ROOTFS/home/peplive/" 2>/dev/null || true
        fi
        chown -R "${_pep_uid}:${_pep_gid}" "$ROOTFS/home/peplive" 2>/dev/null || true
    fi
    # Empty password for peplive and root, and ensure membership in admin groups.
    if [[ -x "$ROOTFS/usr/bin/passwd" ]]; then
        chroot "$ROOTFS" passwd -d peplive >/dev/null 2>&1 || true
        chroot "$ROOTFS" passwd -d root >/dev/null 2>&1 || true
    fi
    # Direct /etc/shadow edit guarantees an empty hash even if chroot passwd failed.
    if [[ -f "$ROOTFS/etc/shadow" ]]; then
        for _u in peplive root; do
            if grep -q "^${_u}:" "$ROOTFS/etc/shadow" 2>/dev/null; then
                if awk -F: -v u="$_u" 'BEGIN { OFS=":" } $1 == u { $2="" } { print }' \
                    "$ROOTFS/etc/shadow" > "$ROOTFS/etc/shadow.tmp"; then
                    mv "$ROOTFS/etc/shadow.tmp" "$ROOTFS/etc/shadow"
                else
                    rm -f "$ROOTFS/etc/shadow.tmp"
                fi
            else
                printf '%s::20516:0:99999:7:::\n' "$_u" >> "$ROOTFS/etc/shadow"
            fi
        done
    fi
    if [[ -x "$ROOTFS/usr/sbin/usermod" ]]; then
        for _g in sudo users autologin; do
            if grep -q "^${_g}:" "$ROOTFS/etc/group" 2>/dev/null; then
                chroot "$ROOTFS" usermod -aG "${_g}" peplive >/dev/null 2>&1 || true
            fi
        done
    fi
    # Direct /etc/group edit as belt-and-braces group membership.
    if [[ -f "$ROOTFS/etc/group" ]]; then
        for _g in sudo users autologin; do
            if grep -q "^${_g}:" "$ROOTFS/etc/group" 2>/dev/null; then
                if awk -F: -v g="$_g" -v u="peplive" \
                    'BEGIN { OFS=":" } $1 == g { if ($4 == "") $4 = u; else if (index("," $4 ",", "," u ",") == 0) $4 = $4 "," u } { print }' \
                    "$ROOTFS/etc/group" > "$ROOTFS/etc/group.tmp"; then
                    mv "$ROOTFS/etc/group.tmp" "$ROOTFS/etc/group"
                else
                    rm -f "$ROOTFS/etc/group.tmp"
                fi
            fi
        done
    fi
    chown root:root "$ROOTFS/etc/passwd" "$ROOTFS/etc/shadow" "$ROOTFS/etc/group" "$ROOTFS/etc/gshadow" 2>/dev/null || true
    chmod 0644 "$ROOTFS/etc/passwd" "$ROOTFS/etc/group" 2>/dev/null || true
    chmod 0640 "$ROOTFS/etc/shadow" "$ROOTFS/etc/gshadow" 2>/dev/null || true
    echo "  [slim] live user peplive provisioned in rootfs (empty password, sudo/users/autologin)"
fi

# PAM: empty-password live logins require `nullok` on pam_unix.so.
# Patch the rootfs file statically (newer Peppermint/Trixie images may omit it),
# so serial console login works even before/without live-config.
PAM_AUTH="$ROOTFS/etc/pam.d/common-auth"
if [[ -f "$PAM_AUTH" ]] && grep -q 'pam_unix\.so' "$PAM_AUTH" 2>/dev/null; then
    if grep -q 'pam_unix\.so.*nullok' "$PAM_AUTH"; then
        :
    elif grep -qE 'pam_unix\.so[[:space:]]*$' "$PAM_AUTH"; then
        sed -i -E 's/(pam_unix\.so)[[:space:]]*$/\1 nullok/' "$PAM_AUTH"
        echo "  [slim] added PAM nullok to /etc/pam.d/common-auth"
    else
        sed -i -E 's/(pam_unix\.so)[[:space:]]+/\1 nullok /' "$PAM_AUTH"
        echo "  [slim] added PAM nullok to /etc/pam.d/common-auth"
    fi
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
