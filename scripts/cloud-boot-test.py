#!/usr/bin/env python3
"""PEPPIX + GLEAMOS — cloud QEMU boot test (no KVM required, serial console).

Boots the built live ISO in QEMU (TCG), waits for the serial login prompt,
logs in as the live user WITHOUT a password (falling back to legacy passwords
only to report that the no-password change failed), runs diagnostics inside the
VM and writes everything to boot-test-logs/.

Usage: python3 scripts/cloud-boot-test.py [path/to/iso]
"""
import json
import os
import re
import sys
import time

import pexpect

ISO = sys.argv[1] if len(sys.argv) > 1 else "dist/peppix-gleamos-1.0-amd64.iso"
OUT = "boot-test-logs"
os.makedirs(OUT, exist_ok=True)

QEMU = [
    "qemu-system-x86_64",
    "-m", "1536",
    "-smp", "2",
    "-cdrom", ISO,
    "-boot", "d",
    "-display", "none",
    "-serial", "stdio",
    "-monitor", "none",
    "-no-reboot",
    "-accel", "tcg,thread=multi",
]

# (name, shell command) — order matters only for readability
CHECKS = [
    ("os_release", "head -8 /etc/os-release"),
    ("issue", "cat /etc/issue 2>/dev/null | head -3"),
    ("uname", "uname -a"),
    ("cpu", "nproc; lscpu 2>/dev/null | grep -m1 'Model name'"),
    ("mem", "free -m"),
    ("uptime", "uptime"),
    ("tier", "cat /run/gleam-tier 2>&1 || echo MISSING"),
    ("low_spec_marker", "test -f /run/gleam-low-spec && echo low-spec-marker-present || echo missing"),
    ("lite", "gleam lite status 2>&1 || true"),
    ("gleam_status", "gleam status 2>&1 | head -12 || true"),
    ("lightdm", "systemctl is-active lightdm 2>&1; systemctl is-active graphical.target 2>&1"),
    ("failed_units", "systemctl --failed --no-legend --no-pager 2>&1 | head -15"),
    ("sessions", "ls -1 /usr/share/wayland-sessions /usr/share/xsessions 2>&1"),
    ("binaries", "ls -1 /usr/libexec/cutefish-compat/ 2>&1 | tr '\\n' ' '"),
    ("wallpapers", "ls /usr/share/backgrounds/cutefishos 2>/dev/null | wc -l"),
    ("processes", "ps -eo rss=,comm= --sort=-rss | head -12"),
    ("graphical_procs", "ps -eo rss=,comm=,args= | grep -Ei 'lightdm|Xorg|XLibre|cutefish|xfce4-session|gleamd' | grep -v grep | head -12"),
    ("gleamd_rss_kb", "ps -o rss=,comm= -C gleamd 2>/dev/null || echo 'gleamd not running'"),
    ("systemd_analyze", "systemd-analyze 2>&1 | head -6"),
    ("systemd_blame", "systemd-analyze blame 2>&1 | head -12"),
    ("swap_zram", "swapon --show 2>/dev/null | head -5; zramctl 2>/dev/null | head -5; true"),
    ("commands", "for c in gleam cf-spotlight-ui gleam-wallpaper-daemon gleam-update gleam-welcome cf-spotlight; do printf '%s=%s ' \"$c\" \"$(command -v $c 2>/dev/null || echo MISSING)\"; done; echo"),
    # Passwordless / no-lock / root-default guarantees
    ("password_status", "for u in root peplive user; do id \"$u\" >/dev/null 2>&1 && { printf '%s: ' \"$u\"; passwd -S \"$u\" 2>&1; }; done; true"),
    ("shadow_root", "sudo -n awk -F: '$1==\"root\"{print \"root_shadow=\" ($2==\"\" ? \"EMPTY\" : \"SET\")}' /etc/shadow 2>&1"),
    ("sudo_nopasswd", "sudo -n true 2>&1 && echo SUDO_NOPASSWD_OK || echo SUDO_REQUIRES_PASSWORD"),
    ("sudoers", "sudo -n grep -E '^(Defaults|root|%sudo)' /etc/sudoers.d/99-peppix-gleam 2>&1 || echo MISSING"),
    ("pam", "grep -E 'pam_unix.so' /etc/pam.d/common-auth"),
    ("lightdm_effective", "lightdm --show-config 2>/dev/null | grep -iE 'autologin|user-session' | head -12 || true; echo '--- drop-ins ---'; cat /etc/lightdm/lightdm.conf.d/*.conf 2>/dev/null"),
    ("lock_screen", "cat /etc/xdg/autostart/light-locker.desktop 2>&1 | head -8; echo '--- xflock4 ---'; head -4 /usr/bin/xflock4 2>&1; echo '--- running lockers ---'; ps -C light-locker,xfce4-screensaver,xscreensaver -o comm= 2>/dev/null | grep -q . && echo LOCKER_RUNNING || echo NO_LOCKER_RUNNING"),
    ("live_component", "ls -l /var/lib/live/config/peppix-gleam 2>&1; systemctl is-active live-config.service 2>&1"),
    # High-performance / no-glass-style defaults
    ("glass_config", "cat ~/.config/cutefish/services.conf 2>&1; echo '--- shell.conf ---'; cat ~/.config/cutefish/shell.conf 2>&1; echo '--- gtk ---'; cat ~/.config/gtk-3.0/settings.ini 2>&1"),
    ("skel_defaults", "cat /etc/skel/.config/cutefish/services.conf 2>&1; echo '---'; cat /etc/skel/.config/cutefish/shell.conf 2>&1"),
    ("xfce_compositor", "cat /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml 2>&1 | head -14"),
    ("cpu_governor", "cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo no-cpufreq"),
    # Minimal-RAM: wait for the graphical desktop to settle, then measure idle RAM
    ("desktop_ready", "for i in $(seq 1 90); do pgrep -f '[c]utefish-compositor' >/dev/null 2>&1 && { echo compositor-running; break; }; sleep 2; done; sleep 15; echo '--- uptime ---'; uptime; echo '--- graphical procs ---'; ps -eo rss=,comm=,args= | grep -Ei 'lightdm|cutefish|gleamd' | grep -v grep | head -20"),
    ("idle_ram", "sleep 20; awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{printf \"idle_total_mb=%d idle_used_mb=%d idle_available_mb=%d\\n\", t/1024, (t-a)/1024, a/1024}' /proc/meminfo; free -m; echo '--- top rss ---'; ps -eo rss=,comm= --sort=-rss | head -15; echo '--- zram ---'; swapon --show 2>/dev/null | head -5; zramctl 2>/dev/null | head -3; true"),
    ("light_services", "for u in avahi-daemon.service cups-browsed.service ModemManager.service cron.service smartmontools.service lm-sensors.service cups.service; do printf '%s=%s ' \"$u\" \"$(systemctl is-active \"$u\" 2>/dev/null || true)\"; done; echo"),
    # Minimal-RAM: Xfce/base autostart helpers excluded from Cutefish + no leftover daemons
    ("autostart_filter", "for f in nm-applet print-applet pulseaudio xfce4-clipman-plugin-autostart xfce4-notifyd xfce4-power-manager xfsettingsd xiccd polkit-mate-authentication-agent-1 org.gnome.SettingsDaemon.DiskUtilityNotify; do p=/etc/xdg/autostart/$f.desktop; [ -f \"$p\" ] && printf '%s=%s ' \"$f\" \"$(grep -q 'NotShowIn=.*Cutefish' \"$p\" && echo cutefish-excluded || echo NOT-excluded)\"; done; echo"),
    ("autostart_procs", "out=$(for p in '[x]fsettingsd' '[x]fce4-power-manager' '[x]fce4-notifyd' '[x]fce4-clipman' '[n]m-applet' '[x]iccd' '[p]ulseaudio' '[p]rint-applet' '[p]olkit-mate-authentication-agent-1'; do pgrep -af \"$p\" || true; done); if [ -n \"$out\" ]; then printf '%s\\n' \"$out\"; else echo none; fi"),
    ("idle_daemons", "out=$(for p in '[g]leam-welcome' '[g]leam-wallpaper' '[g]nome-keyring-daemon' '[g]cr-ssh-agent' '[m]pris-proxy' '[p]ipewire -c'; do pgrep -af \"$p\" || true; done); if [ -n \"$out\" ]; then printf '%s\\n' \"$out\"; else echo none; fi"),
]

# The live user peplive should have NO password; empty-password candidates come
# first. Legacy passwords are tried last only so the diagnostics can report
# that the no-password change did not take effect (gating check fails then).
LOGIN_CANDIDATES = [
    ("peplive", ""),
    ("user", ""),
    ("root", ""),
    ("peplive", "live"),
    ("peplive", "peplive"),
    ("user", "live"),
    ("user", "user"),
]

log_path = os.path.join(OUT, "serial.log")
diag_path = os.path.join(OUT, "diagnostics.txt")
json_path = os.path.join(OUT, "result.json")

outputs = {}
result = {
    "iso": ISO,
    "iso_bytes": os.path.getsize(ISO) if os.path.exists(ISO) else None,
    "timestamp_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    "checks": {},
    "outputs": {},
    "passed": False,
    "error": None,
}

logf = open(log_path, "w", errors="replace")
child = None
t0 = time.time()
boot_seconds = None


def run_cmd(name, cmd, timeout=300):
    begin = f'__PEP_{name}_BEGIN__'
    end = f'__PEP_{name}_END__'
    # Quotes around the marker name in the echoed command line prevent the
    # expect pattern from matching the shell's input echo.
    line = f'echo __PEP_"{name}"_BEGIN__; {cmd}; echo __PEP_"{name}"_END__'
    child.sendline(line)
    child.expect_exact(begin, timeout=timeout)
    start = time.time()
    child.expect_exact(end, timeout=timeout)
    out = child.before or ""
    out = out.replace("\r", "")
    outputs[name] = out.strip("\n")
    print(f"--- [{name}] ({time.time()-start:.1f}s) ---")
    print(outputs[name])
    sys.stdout.flush()


try:
    print(f"Booting {ISO} in QEMU (TCG, 1536 MB RAM, 2 vCPU)...")
    child = pexpect.spawn(
        QEMU[0], QEMU[1:],
        timeout=2700,
        encoding="utf-8",
        codec_errors="replace",
        maxread=65536,
    )
    child.logfile_read = logf

    print("Waiting for serial login prompt (up to 45 min under TCG)...")
    child.expect(r"login: ", timeout=2700)
    boot_seconds = round(time.time() - t0, 1)
    print(f"Reached login prompt after {boot_seconds}s")
    result["checks"]["booted_to_login"] = True
    result["boot_seconds_to_login"] = boot_seconds

    logged_in = False
    used_creds = None
    for user, pw in LOGIN_CANDIDATES:
        print(f"Trying login {user!r} / {pw!r}...")
        child.sendline(user)
        idx = child.expect([r"Password: ", r"@[^\r\n]*[#$] ", r"login: "], timeout=45)
        if idx == 1:
            logged_in, used_creds = True, f"{user}/(no password)"
            break
        if idx == 2:
            # back at a login prompt already (e.g. empty password account) — try next
            continue
        child.sendline(pw)
        idx2 = child.expect([r"@[^\r\n]*[#$] ", r"Login incorrect", r"login: "], timeout=60)
        if idx2 == 0:
            logged_in, used_creds = True, f"{user}/{pw}"
            break
        if idx2 == 1:
            child.expect(r"login: ", timeout=30)
        # else: already at login prompt again; small pause before next attempt
        time.sleep(0.5)
    if not logged_in:
        raise RuntimeError("could not log in with any credential candidate: " + repr(LOGIN_CANDIDATES))
    print(f"Logged in as live user on ttyS0 with {used_creds!r}")
    result["checks"]["login_ok"] = True
    result["login_credentials"] = used_creds

    for name, cmd in CHECKS:
        run_cmd(name, cmd)

    # Best-effort clean shutdown; then terminate QEMU if it's still alive
    try:
        child.sendline("sudo -n poweroff -f 2>/dev/null || true")
        child.expect(pexpect.EOF, timeout=20)
    except Exception:
        pass
    try:
        child.terminate(force=True)
    except Exception:
        pass

except Exception as e:  # noqa: BLE001
    result["error"] = repr(e)
    print(f"BOOT-TEST-ERROR: {e!r}", file=sys.stderr)
    try:
        print("--- last 60 lines of serial log ---")
        lines = open(log_path, errors="replace").read().splitlines()
        print("\n".join(lines[-60:]))
    except Exception:
        pass
    if child is not None:
        try:
            child.terminate(force=True)
        except Exception:
            pass
finally:
    try:
        logf.close()
    except Exception:
        pass

# Evaluate key checks
c = result["checks"]
c["booted_to_login"] = bool(c.get("booted_to_login", False))
c["login_ok"] = bool(c.get("login_ok", False))
osr = outputs.get("os_release", "")
c["branding_peppix_gleamos"] = "PEPPIX + GLEAMOS" in osr
c["branding_debian_trixie"] = "trixie" in osr.lower()
tier = outputs.get("tier", "").strip().splitlines()
tier = tier[-1].strip() if tier else ""
c["tier_vm_fast"] = tier == "vm-fast"
c["tier_value"] = tier
lite = outputs.get("lite", "")
c["lite_mode_on"] = "Lite Mode: ON" in lite
low = outputs.get("low_spec_marker", "")
c["low_spec_marker"] = "low-spec-marker-present" in low
sessions = outputs.get("sessions", "").lower()
c["cutefish_session_present"] = "cutefish" in sessions
c["xfce_session_present"] = "xfce" in sessions
lightdm_lines = outputs.get("lightdm", "").strip().splitlines()
c["lightdm_active"] = bool(lightdm_lines) and lightdm_lines[0].strip() == "active"
c["graphical_target_active"] = len(lightdm_lines) > 1 and lightdm_lines[1].strip() == "active"
# NOTE: gleamd only exists in a graphical session; informational, not gating.
c["gleamd_running"] = "gleamd" in outputs.get("gleamd_rss_kb", "") and "not running" not in outputs.get("gleamd_rss_kb", "")

# Passwordless / no-lock / root-default checks
creds = result.get("login_credentials") or ""
c["login_empty_password"] = creds.endswith("/") or "(no password)" in creds
c["sudo_nopasswd_ok"] = "SUDO_NOPASSWD_OK" in outputs.get("sudo_nopasswd", "")
c["root_password_empty"] = "root_shadow=EMPTY" in outputs.get("shadow_root", "")
c["pam_nullok"] = "nullok" in outputs.get("pam", "")
le = outputs.get("lightdm_effective", "")
c["autologin_configured"] = (
    "autologin-user=" in le
    and "autologin-session=cutefish-wayland" in le
    and "user-session=cutefish-wayland" in le
)
lock = outputs.get("lock_screen", "")
lock_l = lock.lower()
c["lockscreen_disabled"] = (
    ("hidden=true" in lock_l or "no such file" in lock_l or "cannot access" in lock_l)
    and "disabled by default" in lock
    and "no_locker_running" in lock_l
)

# High-performance / no-glass-style checks
gc = outputs.get("glass_config", "")
c["glass_style_disabled"] = (
    "ReduceTransparency=true" in gc
    and "ContinuousCorners=false" in gc
    and "Style=1" in gc
    and "MagnifiedIconSize=48" in gc
    and "gtk-enable-animations=false" in gc
)
xf = outputs.get("xfce_compositor", "")
c["xfce_compositing_off"] = 'name="use_compositing"' in xf and 'value="false"' in xf
c["cpu_governor"] = outputs.get("cpu_governor", "unknown").strip()
iso_b = result.get("iso_bytes")
c["iso_under_2gb"] = bool(iso_b) and iso_b <= 2_000_000_000

# Minimal-RAM checks (desktop running, idle RAM <= 500 MB, heavy background services masked)
dr = outputs.get("desktop_ready", "")
c["desktop_compositor_running"] = "compositor-running" in dr or "cutefish-compositor" in dr
idle = outputs.get("idle_ram", "")
m_idle = re.search(r"idle_used_mb=(\d+)", idle)
c["idle_ram_used_mb"] = int(m_idle.group(1)) if m_idle else None
c["idle_ram_under_500mb"] = bool(m_idle and int(m_idle.group(1)) <= 500)
lsvc = outputs.get("light_services", "")
c["light_services_masked"] = all(
    f"{u}=inactive" in lsvc
    for u in ("avahi-daemon.service", "cups-browsed.service", "ModemManager.service",
              "cron.service", "smartmontools.service", "lm-sensors.service", "cups.service")
)
af = outputs.get("autostart_filter", "")
c["base_autostart_excluded"] = "NOT-excluded" not in af and "cutefish-excluded" in af
c["no_base_autostart_procs"] = outputs.get("autostart_procs", "").strip() == "none"
c["idle_daemons_stopped"] = outputs.get("idle_daemons", "").strip() == "none"

gating = [
    "booted_to_login",
    "login_ok",
    "login_empty_password",
    "branding_peppix_gleamos",
    "branding_debian_trixie",
    "tier_vm_fast",
    "lite_mode_on",
    "cutefish_session_present",
    "sudo_nopasswd_ok",
    "root_password_empty",
    "pam_nullok",
    "autologin_configured",
    "lockscreen_disabled",
    "glass_style_disabled",
    "xfce_compositing_off",
    "desktop_compositor_running",
    "idle_ram_under_500mb",
    "light_services_masked",
    "base_autostart_excluded",
    "no_base_autostart_procs",
    "idle_daemons_stopped",
]
failed = [k for k in gating if not c.get(k)]

result["outputs"] = outputs
result["passed"] = not failed and not result["error"]
result["failed_checks"] = failed
result["duration_seconds"] = round(time.time() - t0, 1)

with open(diag_path, "w", errors="replace") as f:
    f.write(f"# PEPPIX + GLEAMOS cloud QEMU boot test\n")
    f.write(f"# ISO: {ISO}\n# When: {result['timestamp_utc']}\n")
    f.write(f"# Boot seconds to login prompt: {result.get('boot_seconds_to_login')}\n\n")
    f.write("## Key checks\n")
    for k, v in c.items():
        f.write(f"{k}: {v}\n")
    f.write("\n## Outputs\n")
    for name, _ in CHECKS:
        f.write(f"\n### {name}\n{outputs.get(name, '<not collected>')}\n")

with open(json_path, "w") as f:
    json.dump(result, f, indent=2)

print("\n================ RESULT ================")
print(json.dumps({k: v for k, v in result.items() if k != "outputs"}, indent=2))
sys.exit(0 if result["passed"] else 1)
