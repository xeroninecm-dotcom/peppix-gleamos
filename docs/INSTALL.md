# INSTALLATION — PEPPIX + GLEAMOS 1.0

## 1. Where to get the ISO

Per project Rules 1 & 2, the ISO is built in the cloud (not on this PC) and **only after the user asks for a build**.

1. Ask the user before starting a build. Pushing commits does not trigger anything (the workflow is manual-only).
2. Open **Actions → "Build PEPPIX + GLEAMOS ISO" → Run workflow** (or `gh workflow run build-iso.yml`).
   - Optional inputs: `peppermint_iso_url`, `gleamos_iso_url` (defaults point to PeppermintOS Debian Trixie amd64 and GleamOS v1.3.0).
3. When the run finishes, download the artifact `peppix-gleamos-1.0-amd64-iso` and extract `peppix-gleamos-1.0-amd64.iso`.
4. Verify: `sha256sum peppix-gleamos-1.0-amd64.iso` against `SHA256SUMS.txt` from the artifact.

> Local fallback (only if the user explicitly asks; heavy — not allowed by default): `bash scripts/build-all.sh` on Linux with the build dependencies installed. It produces `iso/peppix-gleamos-1.0-amd64.iso`.

## 2. Copy to the Ventoy pendrive (non-destructive)

The pendrive is at `/media/mvp/Ventoy` (29 GB, exFAT, Ventoy). Copying an ISO there adds a new boot option — it does NOT erase the other ISOs or the drive.

```bash
cp ~/os-build/peppix-gleam/iso/peppix-gleamos-1.0-amd64.iso /media/mvp/Ventoy/
sync
```

Then reboot, enter the firmware boot menu (F12/F9/Esc depending on PC), choose the USB drive → Ventoy menu → `peppix-gleamos-1.0-amd64.iso`.

Safe choices:
- **Try live mode first** — nothing is written to internal disks.
- Only use the installer if you explicitly intend to install; **never select the SparkyLinux partition** or any disk you do not want to erase.

## 3. What you get

- **Foundation:** Peppermint OS (Debian 13 Trixie, APT, NetworkManager, PulseAudio/PipeWire, printer support, Xfce 4).
- **Added desktop:** Cutefish Flow (Wayland) from GleamOS 1.2.8/1.3.0 packages — LightDM **autologins directly into Cutefish (Wayland)** with no password prompt.
- **Fallback session:** Xfce (Peppermint) stays installed; run `gleam session xfce` to switch the autologin/default session to Xfce (immediately restarts LightDM), and `gleam session cutefish` to switch back. `gleam session status` shows the current selection.
- **No password / no lock screen / root by default:**
  - Live user `peplive` has an empty password; console login accepts Enter for the password.
  - `sudo` is passwordless for everyone (also `root`), polkit never prompts.
  - The `root` account is enabled with `/bin/bash` and an empty password.
  - Lock screens are disabled: `light-locker` autostart is hidden/removed, `light-locker`, `light-locker-command` and `xflock4` are no-ops, and Xfce power-manager `lock-screen` is `false`.
  - The same defaults are applied on an installed system at first boot by `gleam-firstboot.service`.
- **GleamOS apps/features integrated:**
  - `gleamd` hotkey daemon + Spotlight (`cf-spotlight`, Win / Alt+Space)
  - Gleam Wallpaper Studio + 31 wallpapers (in `/usr/share/backgrounds/cutefishos/`)
  - Gleam Web Apps (`gleam webapps` / `gleam-webapps`)
  - Gleam Updater (`gleam update`)
  - Gleam Welcome (`gleam welcome`)
  - System health tools (`gleam bench`, `gleam doctor`, `gleam gpu`, `gleam boost`)
  - Gleam Store (`gleam store`)
  - Clipboard history (`gleam clip`, Win+V)
  - **High-performance / no-glass Lite Mode** (`gleam lite status|on|off|toggle`), default **ON on every machine**, with a persistent opt-out.
  - Compatibility helpers (Wine/Waydroid/Darling scripts; layers are on-demand, 0 MB idle, disabled in Lite Mode).

## 4. High-performance Lite Mode & no-glass style (default)

`gleam-hw-tune.service` runs before the display manager and writes the hardware tier to `/run/gleam-tier`:

| Tier | Condition | Behaviour |
|------|-----------|-----------|
| `ultra` | > 6.5 GB RAM, modern GPU | high-performance desktop, Lite Mode ON by default |
| `balanced` | 2.5–6.5 GB RAM, modern GPU | high-performance desktop, Lite Mode ON by default |
| `legacy-gpu` | ≤ 4 GB RAM or legacy GPU | **Lite Mode**: no glass/blur, no live wallpapers, reduced transparency |
| `feather` | ≤ 1.6 GB RAM | Lite Mode + extra ZRAM + 1 GB swapfile |
| `vm-fast` | Virtual machine | VM-optimised Lite Mode |

- **No glass style (default):** flat Cutefish surfaces (`ReduceTransparency=true`, `ContinuousCorners=false`), flat non-floating dock (`Style=1`, no icon magnification, no minimize animation), GTK animations off, Xfce compositor off (`xfwm4.xml`), no live wallpapers.
- **Performance governor:** `performance` when on AC/desktop (or no battery), `schedutil`/`ondemand` on battery; plus GleamOS kernel sysctl (BBR, low-latency, MGLRU, THP=madvise) and zram module.
- **Toggle:** `gleam lite on` / `gleam lite off` / `gleam lite status`. `off` enables the glass/Liquid Glass style and persists via `/etc/gleam/lite-mode.conf` (`LITE_MODE=off`) + `~/.config/gleam/manual-glass`; `on` restores high-performance defaults.
- **Override marker:** `~/.config/gleam/manual-glass` (if present, the tuner will not override your transparency/shape preference).

### Minimal RAM at idle (target 400–500 MB, max 500 MB)

The default Cutefish Wayland session is tuned for minimal idle memory (`used = MemTotal − MemAvailable` in `/proc/meminfo`):
- Non-essential background services are masked: Avahi, cups-browsed, ModemManager, cron, smartmontools, lm-sensors, apt-daily/apt-daily-upgrade timers, man-db timer (all reversible with `sudo systemctl unmask <unit>`).
- Printing is socket-activated: CUPS starts automatically when you print (no idle `cupsd`). If needed: `sudo systemctl enable --now cups.service`.
- Xfce/X11/GNOME autostart helpers (xfsettingsd, xfce4-power-manager, xfce4-notifyd, xfce4-clipman, nm-applet, xiccd, pulseaudio, etc.) are excluded from Cutefish and still start in Xfce (`gleam session xfce`).
- Welcome, installer, calendar-reminders and clock-alarms autostart entries are hidden (launch manually: `gleam welcome`, `gleam wallpaper`, etc.); wallpaper restore is one-shot.
- Per-user systemd units `filter-chain`, `mpris-proxy`, `gnome-keyring-daemon`, `gcr-ssh-agent` are masked (unmask with `systemctl --user unmask <unit>`).
- ZRAM (zstd, half of RAM, max 2 GiB, priority 100) is set up automatically for memory pressure.

Trade-offs and exact re-enable commands are in `docs/KNOWN-ISSUES.md` #18. The boot test gates `idle_ram_under_500mb`; measured values will be added to `docs/BENCHMARKS.md` once the next ISO build is approved and run.

## 5. First boot / usage examples

```bash
gleam status          # tier, Lite Mode, CPU governor, RAM, disk
gleam tier            # current hardware tier
gleam lite status     # high-performance / no-glass mode state
gleam lite off        # opt in to glass effects (persists; `gleam lite on` restores)
gleam session xfce    # switch default/autologin session to Xfce (X11)
gleam session cutefish # switch back to Cutefish (Wayland)
gleam bench           # system health card
gleam spotlight       # Spotlight search
gleam webapps         # web apps studio
gleam wallpaper       # wallpaper studio
gleam welcome         # welcome / starter picks
gleam update check    # OTA update check (or apt if unavailable)
gleam doctor --fix    # self-heal audio/Wi-Fi/GPU/ZRAM
```

## 6. Known limitations at install time

See `docs/KNOWN-ISSUES.md` and `docs/RECOVERY.md`.
