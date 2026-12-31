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
  - Hardware-adaptive **Lite Mode** (`gleam lite status|on|off|toggle`), default ON on ≤4 GB RAM.
  - Compatibility helpers (Wine/Waydroid/Darling scripts; layers are on-demand, 0 MB idle, disabled in Lite Mode).

## 4. Lite Mode (4 GB RAM default)

`gleam-hw-tune.service` runs before the display manager and writes the hardware tier to `/run/gleam-tier`:

| Tier | Condition | Behaviour |
|------|-----------|-----------|
| `ultra` | > 6 GB RAM, modern GPU | full effects |
| `balanced` | 2.5–6 GB RAM, modern GPU | full effects + ZRAM |
| `legacy-gpu` | ≤ 4 GB RAM or legacy GPU | **Lite Mode**: no live wallpapers, reduced transparency |
| `feather` | ≤ 1.6 GB RAM | Lite Mode + extra ZRAM + 1 GB swapfile |
| `vm-fast` | Virtual machine | VM-optimised Lite Mode |

Toggle manually: `gleam lite on` / `gleam lite off` / `gleam lite status`.
Override marker: `~/.config/gleam/manual-glass` (if present, tuner will not override your transparency preference).

## 5. First boot / usage examples

```bash
gleam status          # tier, Lite Mode, RAM, disk
gleam tier            # current hardware tier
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
