#!/bin/sh
# PEPPIX + GLEAMOS — first-boot setup for installed systems.
# Live sessions are handled by the live-config component 0045-peppix-gleam.
# Keeps the no-password / no-lock-screen / passwordless-sudo defaults on an
# installed system regardless of what the installer asked for.
set -eu

# Only run on an installed system (never inside a live ISO session).
if [ -d /run/live/medium ] || grep -qw 'boot=live' /proc/cmdline 2>/dev/null
then
    exit 0
fi

MARKER="/var/lib/gleam/firstboot-done"
[ -e "$MARKER" ] && exit 0

_main_user="$(awk -F: '$3 >= 1000 && $3 < 65534 { print $1; exit }' /etc/passwd 2>/dev/null || true)"

# 1. Empty passwords for root + first regular user.
for _u in root ${_main_user:-}
do
    [ -n "${_u}" ] || continue
    id "${_u}" >/dev/null 2>&1 || continue
    usermod -p '' "${_u}" 2>/dev/null || passwd -d "${_u}" >/dev/null 2>&1 || true
done

# 2. Root usable by default.
usermod -s /bin/bash root 2>/dev/null || true
usermod -U root 2>/dev/null || true

# 3. Main user in admin + autologin groups.
getent group autologin >/dev/null 2>&1 || groupadd -r autologin 2>/dev/null || true
if [ -n "${_main_user:-}" ]
then
    usermod -a -G sudo,users,autologin "${_main_user}" 2>/dev/null || true
    /usr/libexec/cutefish-compat/gleam-session-config "${_main_user}" cutefish-wayland
fi

# 4. Passwordless sudo: make sure sudoers.d is included and our file is valid.
if [ -f /etc/sudoers ] && ! grep -qE '^[[:space:]]*[@#]includedir[[:space:]]+/etc/sudoers\.d' /etc/sudoers
then
    printf '\n@includedir /etc/sudoers.d\n' >> /etc/sudoers
fi
if [ -f /etc/sudoers.d/99-peppix-gleam ]
then
    chown root:root /etc/sudoers.d/99-peppix-gleam 2>/dev/null || true
    chmod 0440 /etc/sudoers.d/99-peppix-gleam
fi

# 5. No lock screens: remove locker autostart entries, neutralize binaries.
rm -f /etc/xdg/autostart/light-locker.desktop \
      /etc/xdg/autostart/xfce4-screensaver.desktop 2>/dev/null || true
for _b in /usr/bin/light-locker /usr/bin/light-locker-command /usr/bin/xflock4
do
    [ -e "${_b}" ] || continue
    cat > "${_b}" <<'EOF'
#!/bin/sh
# PEPPIX + GLEAMOS — screen locking is disabled by default.
exit 0
EOF
    chmod 0755 "${_b}"
done

mkdir -p /etc/xdg/xfce4/xfconf/xfce-perchannel-xml
cat > /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-power-manager" version="1.0">
  <property name="xfce4-power-manager" type="empty">
    <property name="lock-screen" type="bool" value="false"/>
  </property>
</channel>
EOF

mkdir -p /var/lib/gleam
touch "$MARKER"
