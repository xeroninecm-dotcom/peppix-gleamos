#!/usr/bin/env bash
# PEPPIX + GLEAMOS — Build the overlay tree (files to lay over the Peppermint rootfs)
# Re-exec under sudo if needed (source files in GLEAM_ROOT are root-owned).
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
    exec sudo -E bash "$0" "$@"
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GLEAM_ROOT="${GLEAM_ROOT:-/home/mvp/os-build/gleam-root}"
REPO="${REPO:-/home/mvp/os-build/research/gleam-os-repo}"
OVERLAY="$ROOT/build/overlay"
BINS="$ROOT/build/bin"
CONFIG="$ROOT/config"

rm -rf "$OVERLAY"
mkdir -p "$OVERLAY"/{etc,usr,var,local}

echo "== [1/7] Copying Cutefish desktop packages from GleamOS rootfs =="
mapfile -t CF_PKGS < <(grep -E '^Package: (cutefish-|xdg-desktop-portal-cutefish)' "$GLEAM_ROOT/var/lib/dpkg/status" | awk '{print $2}')
echo "  packages: ${CF_PKGS[*]}"
copied=0
for pkg in "${CF_PKGS[@]}"; do
    list="$GLEAM_ROOT/var/lib/dpkg/info/$pkg.list"
    [[ -f "$list" ]] || { echo "  (no .list for $pkg, skipped)"; continue; }
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == "/." ]] && continue
        rel="${p#/}"
        # Skip directory entries (dpkg .list includes /usr/share, /etc, ...) —
        # only regular files and symlinks are copied, never recursive directory trees.
        if [[ -d "$GLEAM_ROOT/$rel" && ! -L "$GLEAM_ROOT/$rel" ]]; then
            continue
        fi
        if [[ -e "$GLEAM_ROOT/$rel" || -L "$GLEAM_ROOT/$rel" ]]; then
            mkdir -p "$OVERLAY/$(dirname "$rel")"
            if (cd "$GLEAM_ROOT" && cp -a --parents "./$rel" "$OVERLAY" 2>/dev/null); then
                copied=$((copied+1))
            fi
        fi
    done < "$list"
done
echo "  copied $copied file entries from Cutefish packages"

echo "== [2/7] Copying GleamOS native binaries (built from source) =="
mkdir -p "$OVERLAY/usr/libexec/cutefish-compat"
for b in "$BINS"/*; do
    [[ -f "$b" ]] || continue
    install -m 0755 "$b" "$OVERLAY/usr/libexec/cutefish-compat/$(basename "$b")"
done
# Fallback runtime libs (libmpv) if the daemon was taken prebuilt
if [[ -d "$ROOT/build/fallback-libs" ]]; then
    mkdir -p "$OVERLAY/usr/lib/x86_64-linux-gnu"
    cp -a "$ROOT/build/fallback-libs/." "$OVERLAY/usr/lib/x86_64-linux-gnu/"
fi

echo "== [3/7] Copying GleamOS wrappers & compat scripts =="
mkdir -p "$OVERLAY/usr/bin" "$OVERLAY/usr/libexec/cutefish-compat" "$OVERLAY/usr/local/bin"
# Wrapper CLIs from GleamOS root (gleam*, cf-*)
for f in "$GLEAM_ROOT"/usr/bin/gleam* "$GLEAM_ROOT"/usr/bin/cf-*; do
    [[ -f "$f" ]] || continue
    # only shell scripts (never copy prebuilt ELF twice)
    if head -c 2 "$f" 2>/dev/null | grep -q '#!'; then
        install -m 0755 "$f" "$OVERLAY/usr/bin/$(basename "$f")"
    fi
done
# Compat helper scripts (exclude compiled UI binaries; those come from build/bin)
for f in "$GLEAM_ROOT"/usr/libexec/cutefish-compat/*; do
    [[ -f "$f" ]] || continue
    if head -c 2 "$f" 2>/dev/null | grep -q '#!'; then
        install -m 0755 "$f" "$OVERLAY/usr/libexec/cutefish-compat/$(basename "$f")"
    fi
done
# Repo system/ tree (fills any missing items, does not overwrite compiled binaries)
if [[ -d "$REPO/system" ]]; then
    cp -a "$REPO/system/usr/bin/." "$OVERLAY/usr/bin/" 2>/dev/null || true
    cp -a "$REPO/system/usr/libexec/cutefish-compat/." "$OVERLAY/usr/libexec/cutefish-compat/" 2>/dev/null || true
    cp -a "$REPO/system/usr/lib/systemd/." "$OVERLAY/usr/lib/systemd/" 2>/dev/null || true
fi
# Our unified CLI (provides tier/status/lite helpers; falls back to wrappers)
install -m 0755 "$ROOT/scripts/gleam-cli" "$OVERLAY/usr/local/bin/gleam"

echo "== [4/7] Layering PEPPIX configs (systemd, autostart, skel, grub) =="
install -Dm0644 "$CONFIG/systemd/10-gleam-sleep.conf"      "$OVERLAY/etc/systemd/sleep.conf.d/10-gleam-sleep.conf"
install -Dm0644 "$CONFIG/systemd/10-gleam-power.conf"      "$OVERLAY/etc/systemd/logind.conf.d/10-gleam-power.conf"
install -Dm0644 "$CONFIG/systemd/10-gleam-fast-shutdown.conf" "$OVERLAY/etc/systemd/system.conf.d/10-gleam-fast-shutdown.conf"
install -Dm0644 "$CONFIG/systemd/gleam-hw-tune.service"    "$OVERLAY/etc/systemd/system/gleam-hw-tune.service"
install -Dm0755 "$CONFIG/systemd/gleam-hw-tune.sh"         "$OVERLAY/usr/libexec/cutefish-compat/gleam-hw-tune.sh"
ln -sf /etc/systemd/system/gleam-hw-tune.service "$OVERLAY/etc/systemd/system/multi-user.target.wants/gleam-hw-tune.service" 2>/dev/null || {
    mkdir -p "$OVERLAY/etc/systemd/system/multi-user.target.wants"
    ln -sf /etc/systemd/system/gleam-hw-tune.service "$OVERLAY/etc/systemd/system/multi-user.target.wants/gleam-hw-tune.service"
}
install -Dm0644 "$CONFIG/grub/99-gleam-sleep.cfg"           "$OVERLAY/etc/default/grub.d/99-gleam-sleep.cfg"
install -Dm0644 "$CONFIG/cutefish/services.conf"            "$OVERLAY/etc/skel/.config/cutefish/services.conf"
install -Dm0644 "$CONFIG/cutefish/shell.conf"               "$OVERLAY/etc/skel/.config/cutefish/shell.conf"
install -Dm0644 "$CONFIG/cutefish/gtk-3.0-settings.ini"     "$OVERLAY/etc/skel/.config/gtk-3.0/settings.ini"
# High-performance / no-glass defaults: Xfce compositor OFF (no shadows/transparency/blur)
install -Dm0644 "$CONFIG/performance/xfwm4.xml"             "$OVERLAY/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
# NOTE: our minimal-RAM autostart overrides are installed in step [6b/7] AFTER the
# GleamOS autostart files are copied from the GleamOS root, so they actually win.

echo "== [4b/7] Layering no-password / no-lockscreen / passwordless-sudo defaults =="
install -Dm0440 "$CONFIG/security/99-peppix-gleam.sudoers" "$OVERLAY/etc/sudoers.d/99-peppix-gleam"
install -Dm0644 "$CONFIG/security/49-peppix-gleam-nopasswd.rules" "$OVERLAY/etc/polkit-1/rules.d/49-peppix-gleam-nopasswd.rules"
install -Dm0644 "$CONFIG/lightdm/50-peppix-gleam.conf" "$OVERLAY/etc/lightdm/lightdm.conf.d/50-peppix-gleam.conf"
# Shared LightDM autologin/session helper (used by live hook, firstboot, `gleam session`)
install -Dm0755 "$CONFIG/session/gleam-session-config" "$OVERLAY/usr/libexec/cutefish-compat/gleam-session-config"
# No lock screen: hide the light-locker autostart and neutralize locker binaries.
install -Dm0644 "$CONFIG/lock/light-locker.desktop" "$OVERLAY/etc/xdg/autostart/light-locker.desktop"
install -Dm0644 "$CONFIG/lock/xfce4-power-manager.xml" "$OVERLAY/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml"
for b in light-locker light-locker-command xflock4; do
    install -Dm0755 "$CONFIG/lock/$b" "$OVERLAY/usr/bin/$b"
done
# Live boot hook (runs after live-config user-setup + sudo components)
install -Dm0755 "$CONFIG/live-config/0045-peppix-gleam" "$OVERLAY/usr/lib/live/config/0045-peppix-gleam"
# Installed-system first-boot hook (counterpart of the live-config hook)
install -Dm0755 "$CONFIG/systemd/gleam-firstboot.sh" "$OVERLAY/usr/libexec/cutefish-compat/gleam-firstboot.sh"
install -Dm0644 "$CONFIG/systemd/gleam-firstboot.service" "$OVERLAY/etc/systemd/system/gleam-firstboot.service"
mkdir -p "$OVERLAY/etc/systemd/system/multi-user.target.wants"
ln -sf /etc/systemd/system/gleam-firstboot.service "$OVERLAY/etc/systemd/system/multi-user.target.wants/gleam-firstboot.service"

echo "== [4c/7] Minimal-RAM defaults (mask non-essential background services) =="
# Masks are symlinks to /dev/null in /etc/systemd/system. Hardware support stays
# in the kernel; re-enable any service with `sudo systemctl unmask <unit>`.
# NetworkManager/WPA/audio/printing sockets/udisks2/upower remain active.
for unit in \
    avahi-daemon.service avahi-daemon.socket \
    cups-browsed.service \
    ModemManager.service \
    cron.service smartmontools.service lm-sensors.service \
    apt-daily.timer apt-daily-upgrade.timer man-db.timer; do
    ln -sf /dev/null "$OVERLAY/etc/systemd/system/$unit"
done

echo "== [5/7] Copying GleamOS assets (wallpapers, thumbs, cutefish configs, fonts) =="
mkdir -p "$OVERLAY/usr/share/backgrounds"
[[ -d "$GLEAM_ROOT/usr/share/backgrounds/cutefishos" ]] && cp -a "$GLEAM_ROOT/usr/share/backgrounds/cutefishos" "$OVERLAY/usr/share/backgrounds/"
[[ -d "$GLEAM_ROOT/usr/share/gleam" ]] && mkdir -p "$OVERLAY/usr/share" && cp -a "$GLEAM_ROOT/usr/share/gleam" "$OVERLAY/usr/share/"
[[ -d "$GLEAM_ROOT/etc/xdg/cutefish-flow" ]] && install -d "$OVERLAY/etc/xdg" && cp -a "$GLEAM_ROOT/etc/xdg/cutefish-flow" "$OVERLAY/etc/xdg/"
[[ -d "$GLEAM_ROOT/etc/gleam" ]] && install -d "$OVERLAY/etc" && cp -a "$GLEAM_ROOT/etc/gleam" "$OVERLAY/etc/"
for f in "$GLEAM_ROOT"/etc/xdg/autostart/gleam-*.desktop "$GLEAM_ROOT"/etc/xdg/autostart/cutefish-*.desktop; do
    [[ -f "$f" ]] || continue
    install -Dm0644 "$f" "$OVERLAY/etc/xdg/autostart/$(basename "$f")"
done
[[ -f "$GLEAM_ROOT/etc/fonts/conf.d/56-cutefish-sans.conf" ]] && \
    install -Dm0644 "$GLEAM_ROOT/etc/fonts/conf.d/56-cutefish-sans.conf" "$OVERLAY/etc/fonts/conf.d/56-cutefish-sans.conf"
for f in "$GLEAM_ROOT"/usr/share/wayland-sessions/*.desktop; do
    [[ -f "$f" ]] || continue
    install -Dm0644 "$f" "$OVERLAY/usr/share/wayland-sessions/$(basename "$f")"
done
echo "== [6/7] Copying GleamOS system tuning files =="
for f in \
    etc/udev/rules.d/60-cutefish-io-scheduler.rules \
    etc/udev/rules.d/65-cutefish-spotlight-input.rules \
    etc/sysctl.d/99-cutefish-flow-lightweight.conf \
    etc/chromium.d/cutefish-flow-perf \
    etc/modprobe.d/gleam-waydroid.conf \
    etc/modprobe.d/gleam-ntfs.conf \
    etc/modprobe.d/cutefish-compat.conf \
    etc/modprobe.d/cutefish-nouveau-atomic.conf \
    etc/modules-load.d/cutefish-compat.conf \
    etc/profile.d/99-gleam-vm.sh \
    etc/initramfs-tools/hooks/zz-gleam-slim-initrd \
    etc/initramfs-tools/conf.d/99-gleam-fast-boot.conf \
    etc/sudoers.d/10-gleam-pwfeedback \
    etc/systemd/system-sleep/99-gleam-sleep.sh \
    etc/pam.d/cutefish-auth \
    etc/pam.d/cutefish-auth-fingerprint \
    etc/pam.d/cutefish-dm \
    etc/pam.d/cutefish-dm-greeter \
    etc/xdg/autostart/gleam-welcome.desktop \
    etc/xdg/autostart/gleam-wallpaper-sync.desktop \
    etc/xdg/autostart/gleam-auto-visual.desktop ; do
    if [[ -e "$GLEAM_ROOT/$f" ]]; then
        mkdir -p "$OVERLAY/$(dirname "$f")"
        cp -a "$GLEAM_ROOT/$f" "$OVERLAY/$f"
    fi
done
# systemd user + system units for Gleam/Cutefish
for d in usr/lib/systemd/user usr/lib/systemd/system etc/systemd/user etc/systemd/system; do
    [[ -d "$GLEAM_ROOT/$d" ]] || continue
    (cd "$GLEAM_ROOT" && find "$d" -maxdepth 3 \( -name '*gleam*' -o -name '*cutefish*' \) 2>/dev/null) | while IFS= read -r rel; do
        mkdir -p "$OVERLAY/$(dirname "$rel")"
        cp -a "$GLEAM_ROOT/$rel" "$OVERLAY/$rel" 2>/dev/null || true
    done
done

echo "== [6b/7] Minimal-RAM autostart + module-load overrides (after GleamOS copies) =="
# PEPPIX autostart overrides: welcome hidden (0 MB idle; launch via `gleam welcome`),
# wallpaper restore is a one-shot `apply` instead of a persistent sync daemon.
install -Dm0644 "$CONFIG/autostart/gleam-welcome.desktop"        "$OVERLAY/etc/xdg/autostart/gleam-welcome.desktop"
install -Dm0644 "$CONFIG/autostart/gleam-wallpaper-sync.desktop" "$OVERLAY/etc/xdg/autostart/gleam-wallpaper-sync.desktop"
install -Dm0644 "$CONFIG/autostart/gleam-auto-visual.desktop"    "$OVERLAY/etc/xdg/autostart/gleam-auto-visual.desktop"
# Hide non-essential Cutefish autostart helpers (still launchable manually)
for a in cutefish-calendar-reminders.desktop cutefish-clock-alarms.desktop cutefish-installer.desktop; do
    f="$OVERLAY/etc/xdg/autostart/$a"
    [[ -f "$f" ]] || continue
    sed -i '/^Hidden=/d;/^X-GNOME-Autostart-enabled=/d' "$f"
    printf '\nHidden=true\nX-GNOME-Autostart-enabled=false\n' >> "$f"
done
# Fix GleamOS's malformed /etc/modules-load.d/cutefish-compat.conf
install -Dm0644 "$CONFIG/systemd/cutefish-compat-modules.conf" "$OVERLAY/etc/modules-load.d/cutefish-compat.conf"
# Per-user systemd masks (symlink to /dev/null):
#   filter-chain     — stock PipeWire filter-chain is unused (no filters configured)
#   mpris-proxy      — Bluetooth media-key bridge (not needed for desktop use)
#   gnome-keyring / gcr-ssh-agent — secret/SSH agent daemons (not needed at idle)
mkdir -p "$OVERLAY/etc/systemd/user"
for u in filter-chain.service mpris-proxy.service \
         gnome-keyring-daemon.service gnome-keyring-daemon.socket \
         gcr-ssh-agent.service gcr-ssh-agent.socket; do
    ln -sf /dev/null "$OVERLAY/etc/systemd/user/$u"
done

echo "== [7/7] Branding =="
install -Dm0644 /dev/stdin "$OVERLAY/etc/os-release" <<'EOF'
PRETTY_NAME="PEPPIX + GLEAMOS (Peppermint base + GleamOS components)"
NAME="PEPPIX + GLEAMOS"
VERSION_ID="1.0"
VERSION="1.0 (Trixie)"
VERSION_CODENAME=trixie
ID=debian
ID_LIKE=debian
HOME_URL="https://github.com/Spidermonkey1234/gleam-os"
SUPPORT_URL="https://github.com/Spidermonkey1234/gleam-os"
BUG_REPORT_URL="https://github.com/Spidermonkey1234/gleam-os/issues"
DEBIAN_CODENAME=trixie
EOF
printf 'PEPPIX + GLEAMOS 1.0 \\n \\l\n\n' > "$OVERLAY/etc/issue"

echo "Overlay ready at $OVERLAY ($(find "$OVERLAY" -type f | wc -l) files, $(du -sh "$OVERLAY" | cut -f1))"
