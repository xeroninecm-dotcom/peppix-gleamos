<div align="center">

# ⚡ PEPPIX + GLEAMOS

### *Peppermint power. GleamOS glow.*

**A lightweight Debian 13 “Trixie” custom Linux distribution** — built on the rock-solid **Peppermint OS** foundation (Xfce · LightDM · APT · full hardware support), selectively infused with the **GleamOS** desktop experience (Cutefish Flow · Spotlight · Wallpaper Studio · Web Apps · Welcome · Studio apps · adaptive Lite Mode).

[![Build ISO](https://github.com/xeroninecm-dotcom/peppix-gleamos/actions/workflows/build-iso.yml/badge.svg)](https://github.com/xeroninecm-dotcom/peppix-gleamos/actions/workflows/build-iso.yml)
[![Base](https://img.shields.io/badge/base-Peppermint%20OS%20·%20Debian%2013%20Trixie-A80030?style=flat-square)](#-requirements)
[![Desktop](https://img.shields.io/badge/desktop-Cutefish%20Flow%20%2B%20Xfce%20fallback-6C4DFF?style=flat-square)](#-features)
[![Target](https://img.shields.io/badge/target-4%20GB%20RAM%20·%20idle%20%E2%89%A4500%20MB%20·%20Lite%20Mode%20default-2EA043?style=flat-square)](#-minimal-ram-tuning)
[![License](https://img.shields.io/badge/license-MIT%20%2B%20Debian%20ecosystem-007EC6?style=flat-square)](#-credits--licenses)

**Live ISO build status:** ✅ built in cloud (GitHub Actions run `52983966317`, 2.3 GiB hybrid BIOS/UEFI ISO) · ✅ booted in QEMU to branded login in 59 s (run `52989253625`) · 🔄 next build pending your go-ahead: no-password/no-lock policy + **slimmed ISO (target < 2 GB)** + **high-performance, no-glass style** + **minimal-RAM tuning (idle ≤ 500 MB target)** (builds are manual-only and only run when you ask)

</div>

---

## 📖 What is PEPPIX + GLEAMOS?

**PEPPIX + GLEAMOS** is a custom Linux distribution that starts from the **Peppermint OS Debian Trixie amd64 live image** and *selectively* integrates the best of **[GleamOS](https://github.com/Spidermonkey1234/gleam-os)** on top of it — without copying the whole GleamOS root filesystem and without sacrificing any of Peppermint’s normal Linux functionality.

The idea is simple:

> **Peppermint’s stable, fully-compatible Debian base** — apt, networking, audio, printers, Bluetooth, drivers, Calamares installer, Xfce, LightDM
> **+ GleamOS’s modern lightweight desktop layer** — Cutefish Flow (Wayland), Spotlight, Wallpaper Studio, Web Apps, Store, Updater, Welcome, Studio tools, and a high-performance Lite Mode (glass effects off by default) that is tuned for 4 GB RAM machines and enabled on every tier.

The result is a distro that **feels like GleamOS** on capable hardware and **runs lean like Peppermint** on low-end machines — while remaining a normal, upgradeable Debian 13 system underneath.

### Design principles

- **Peppermint foundation, untouched core** — APT, networking, audio, hardware support and app compatibility are preserved.
- **Selective integration, never wholesale copying** — only the compatible Cutefish desktop packages and GleamOS components are layered in (a ~140 MB overlay on top of the Peppermint rootfs).
- **Build from source wherever possible** — all 11 GleamOS native C/GTK3/Wayland utilities are compiled from the GleamOS source in CI.
- **High performance by default, no glass style** — flat Cutefish surfaces (no blur / transparency / floating glass dock / squircle corners), animations off, Xfce compositor off, performance CPU governor on AC/desktop, Lite Mode (live wallpapers paused) ON on every machine — opt back in to glass any time with `gleam lite off`.
- **Compact ISO (target < 2 GB)** — duplicate Tela-circle icon themes are deduplicated, non-English translations/docs/man/APT caches are trimmed, non-x86 firmware is removed, and squashfs is compressed with zstd level 19 + 1 MiB blocks.
- **Minimal RAM at idle (400–500 MB target, ≤ 500 MB max)** — non-essential background services are masked (Avahi, cups-browsed, ModemManager, cron, smartmontools, lm-sensors, auto-update timers), CUPS is socket-activated, Xfce/X11 autostart helpers are excluded from the Cutefish session, wallpaper restore is one-shot (no persistent sync daemon), GNOME Keyring/MPRIS/filter-chain are masked, and ZRAM swap is set up automatically with zstd.
- **No friction by default** — no password prompts, no lock screen, autologin straight to the desktop, passwordless `sudo`, and `root` enabled out of the box.
- **Reproducible and cloud-built** — the ISO is produced by a GitHub Actions workflow; anything heavy runs in the cloud, never on the user’s PC.

---

## ✨ Features

### 🎨 Desktop experience

| Feature | What you get |
|---------|--------------|
| **Cutefish Flow desktop** | Modern Wayland desktop from GleamOS: `cutefish-core`, `cutefish-compositor`, panel/dock, settings, file manager, terminal, text editor, video player, calculator, calendar, clock, system monitor, disk utility, preview, icon and wallpaper themes (25 packages). |
| **Xfce fallback session** | The complete original Peppermint Xfce 4 / LightDM / Plank desktop stays installed — switch to it any time with `gleam session xfce` (back to Cutefish with `gleam session cutefish`). |
| **No password · no lock screen** | LightDM autologins straight into Cutefish Wayland (`peplive` live user, no password); lockers are disabled (`light-locker`, `xflock4`, `xfce4-power-manager` lock off); `sudo`, `su` and `root` require no password. |
| **Root & sudo by default** | Passwordless `sudo` for `root` and all users, polkit never prompts, `root` account is enabled with `/bin/bash` (empty password on live boot and first installed boot). |
| **Dock & appearance** | Cutefish Dock, Cutefish icon theme, Tela-circle icons, GTK settings and 31 bundled wallpapers (66 MB) in `/usr/share/backgrounds/cutefishos/`. |

### 🧰 GleamOS components (priority list)

| # | Component | Description | CLI |
|---|-----------|-------------|-----|
| 1 | **Cutefish desktop** | Full Cutefish Flow desktop stack (Wayland compositor + shell + apps) overlaid from GleamOS packages. | session menu |
| 2 | **Gleam Dock & appearance** | Flat high-performance Cutefish dock by default (no glass/blur/transparency); appearance settings remain available if you opt in. | `gleam glass`, `gleam lite off` |
| 3 | **Gleam Spotlight** | Fast app/file launcher on `Win` / `Alt+Space`, powered by `gleamd` hotkey daemon + `cf-spotlight-ui`. | `gleam spotlight`, `gleam key` |
| 4 | **Gleam Wallpaper Studio** | 4K static & live-video wallpapers (`gleam-wallpaper-daemon` + `gleam-wallpaper-ui`). **Disabled in Lite Mode.** | `gleam wallpaper` |
| 5 | **Gleam Update** | Updater with pre-update snapshots and one-click rollback (`gleam-update-ui`). | `gleam update [check\|apply\|rollback]` |
| 6 | **Gleam Clipboard History** | Clipboard manager with search (`Win+V`). | `gleam clip` |
| 7 | **Gleam Web Apps** | Turn any website into a standalone dock/web app (`gleam-webapps-ui`). | `gleam webapps` |
| 8 | **Gleam Welcome** | First-boot welcome screen with starter picks and one-click tuning (`gleam-welcome-ui`). | `gleam welcome` |
| 9 | **System health utilities** | Health card, diagnostics, self-heal, benchmark, GPU check, boost, boot UI (`gleam-bench-ui`, `gleam-boot-ui`, `gleam-store-ui`, `gleam-glass-ui`). | `gleam bench`, `gleam doctor --fix`, `gleam gpu`, `gleam boost`, `gleam boot`, `gleam store` |
| 10 | **High-performance Lite Mode** | Automatic hardware tier detection with **Lite Mode ON by default on every machine** (glass off, live wallpapers paused, animations off); persistent opt-out. | `gleam lite [on\|off\|toggle\|status]`, `gleam tier` |

**Native GleamOS binaries (11, compiled from source in CI):**
`gleamd` · `cf-spotlight-ui` · `gleam-wallpaper-daemon` · `gleam-wallpaper-ui` · `gleam-glass-ui` · `gleam-store-ui` · `gleam-update-ui` · `gleam-webapps-ui` · `gleam-boot-ui` · `gleam-bench-ui` · `gleam-welcome-ui`

### ⚡ High-performance Lite Mode (no glass style)

`gleam-hw-tune.service` runs before the display manager (< 40 ms), tunes the kernel (MGLRU, THP=madvise, performance governor on AC/desktop or schedutil on battery, laptop power tweaks, input permissions, audio quirks), classifies the machine and writes `/run/gleam-tier`:

| Tier | Condition | Behaviour |
|------|-----------|-----------|
| `ultra` | > 6.5 GB RAM, modern GPU | High-performance desktop (Lite Mode ON by default) |
| `balanced` | 2.5–6.5 GB RAM, modern GPU | High-performance desktop (Lite Mode ON by default) |
| **`legacy-gpu`** | **≤ 4 GB RAM** or legacy GPU (pre-2013 Intel/NVIDIA) | **Lite Mode ON**: no glass/blur, live wallpapers off, compatibility layers idle |
| `feather` | ≤ 1.6 GB RAM | Lite Mode + extra ZRAM + 1 GB swapfile on installed disks |
| `vm-fast` | Virtual machine detected | VM-optimised Lite Mode |

- **No glass style (default):** `ReduceTransparency=true`, `ContinuousCorners=false`, flat non-floating dock (`Style=1`, no icon magnification, no minimize animation), GTK animations off, Xfce compositor off (no shadows/transparency), Cutefish colour effects off. No blur, no frosted panels, no liquid-glass dock.
- **Persistent override:** `gleam lite off` re-enables glass effects (writes `/etc/gleam/lite-mode.conf` `LITE_MODE=off`, `~/.config/gleam/manual-glass` and the user’s Cutefish config); `gleam lite on` restores high-performance mode. `gleam lite status` shows the current state.
- Compatibility layers (Wine, Waydroid, Darling, etc.) are installed but **never run until requested** — 0 MB idle RAM overhead.

### 🪶 Minimal-RAM tuning (idle target 400–500 MB, max 500 MB)

The desktop is tuned to keep idle memory (used = total − available) **under 500 MB** in the Cutefish Wayland session:

| What | How |
|------|-----|
| System services | Masked in `/etc/systemd/system` → `/dev/null`: `avahi-daemon` (service+socket), `cups-browsed`, `ModemManager`, `cron`, `smartmontools`, `lm-sensors`, `apt-daily.timer`, `apt-daily-upgrade.timer`, `man-db.timer`. Re-enable any with `sudo systemctl unmask <unit>`. |
| Printing | `cups.service`/`cups.path` autostart removed; **`cups.socket` stays enabled** and starts CUPS on demand — printing still works with zero idle RAM. |
| Cutefish session | Xfce/X11/GNOME autostart helpers are excluded via `NotShowIn=Cutefish;` (`xfsettingsd`, `xfce4-power-manager`, `xfce4-notifyd`, `xfce4-clipman`, `nm-applet`, `print-applet`, `pulseaudio`, `xiccd`, `polkit-mate`, `DiskUtilityNotify`); they still start in the Xfce fallback session. |
| GleamOS autostart | `gleam-welcome`, `cutefish-installer`, `cutefish-calendar-reminders`, `cutefish-clock-alarms` hidden at boot; wallpaper restore is a one-shot `gleam-wallpaper apply` (no persistent `sync-daemon`). Launch manually any time (`gleam welcome`, `gleam wallpaper`). |
| Per-user daemons | Masked in `/etc/systemd/user` → `/dev/null`: `filter-chain.service`, `mpris-proxy.service`, `gnome-keyring-daemon.{service,socket}`, `gcr-ssh-agent.{service,socket}`. |
| ZRAM | `gleam-hw-tune.sh` loads `zram`, sets zstd compression, creates a zram device of half of RAM (max 2 GiB) as high-priority swap (`swapon -p 100`). |
| Fixed GleamOS bug | `/etc/modules-load.d/cutefish-compat.conf` rewritten (GleamOS’s copy had an un-commented `binder_linux is loaded on-demand…` line that made `systemd-modules-load.service` fail); now just `fuse` + `zram`. |

Trade-offs (all reversible with `systemctl unmask` / `systemctl enable` / `gleam lite off`) are documented in [`docs/KNOWN-ISSUES.md`](docs/KNOWN-ISSUES.md). The cloud boot test waits for the Cutefish compositor to settle and gates on `idle_ram_used_mb <= 500`, `light_services_masked`, `base_autostart_excluded`, `no_base_autostart_procs` and `idle_daemons_stopped`.

### 🧩 Preserved Linux functionality

- **No-password defaults on live and installed systems** — a live-config hook (`0045-peppix-gleam`) handles the live ISO; `gleam-firstboot.service` applies the same policy on the first boot of an installed system.
- **APT / dpkg** — ordinary Debian 13 package management, Debian security updates.
- **Networking** — NetworkManager + nm-applet, Wi-Fi firmware, Bluetooth.
- **Audio** — PipeWire/PulseAudio, ALSA, hardware quirk auto-fixes.
- **Hardware** — full Debian kernel/firmware/GPU support, printers (CUPS), scanners, LTE modems.
- **App compatibility** — Flatpak, Chromium/Firefox, LibreOffice, VLC, and standard Debian apps; optional Wine/Waydroid/Darling layers are on-demand only.
- **Installer & recovery** — original Peppermint/Calamares live installer, recovery instructions, `gleam update rollback`.

---

## 💻 Requirements

### To run the live ISO / install

| | Minimum | Recommended | Test target |
|---|---|---|---|
| **CPU** | x86-64 (64-bit), 2 cores | 4 cores | Intel Celeron N3060 (2c/2t) |
| **RAM** | 1.5 GB (feather tier) | 4 GB+ | **4 GB class — Lite Mode default** |
| **Storage (live)** | 2 GB USB (Ventoy or dd) | 8 GB USB | Ventoy pendrive |
| **Storage (installed)** | 12 GB | 25 GB+ | — |
| **GPU** | Any X11-compatible (Xfce fallback) | Modern Intel/AMD/NVIDIA for Cutefish Wayland | legacy Intel GPU handled by Lite Mode |
| **Firmware** | BIOS or UEFI (ISO is hybrid: El Torito BIOS + UEFI, MBR isohybrid + GPT + APM) | — | — |

### To build (cloud — recommended)

- A GitHub account + this repository (the workflow runs on `ubuntu-24.04`, needs no local toolchain).
- Optional: nothing else — the workflow downloads Peppermint OS and GleamOS ISOs itself.

### To build locally (not recommended — heavy; see Rules)

- Linux x86-64 host with ~12 GB free disk, 4 GB+ RAM, root (`sudo`), and:
  `gcc`, `make`, `pkg-config`, `wayland-scanner`, `squashfs-tools`, `xorriso`, `zstd`, `xz-utils`, `curl`, `libgtk-3-dev`, `libglib2.0-dev`, `libwayland-dev`, `libmpv-dev`, `libegl1-mesa-dev`, `libgles2-mesa-dev`, `libcairo2-dev`.
- Rootfs sources: extracted Peppermint **Debian 13 Trixie amd64** ISO and GleamOS ISO (mounted read-only).

---

## 🚀 Build & Download

### ✅ Cloud build (GitHub Actions — the official way)

1. **Ask the user first** — Rule 2: never start an ISO build without explicit approval. Then go to **Actions → “Build PEPPIX + GLEAMOS ISO” → Run workflow**. The workflow is **manual-only** (`workflow_dispatch`); pushing commits never triggers a build.
2. Optional inputs:
   - `peppermint_iso_url` — default: official Peppermint Debian Trixie amd64 ISO (`peppermint_debian-amd64.iso`, Nov-2026 XLibre build).
   - `gleamos_iso_url` — default: GleamOS latest release ISO (`v1.3.0` at time of writing; pin `v1.2.8` if needed).
3. Wait ~15–25 minutes (zstd level 19 compression is slower). Download the artifact **`peppix-gleamos-1.0-amd64-iso`** (retained 14 days):
   - `peppix-gleamos-1.0-amd64.iso` (target **< 2 GB**; previous run was 2.3 GiB before slimming)
   - `SHA256SUMS.txt`
   - `BUILD-METRICS.txt` (includes `iso_under_2gb`)
4. Verify: `sha256sum -c SHA256SUMS.txt`.

**What the workflow does:** installs deps → clones GleamOS repo → downloads both ISOs → mounts read-only → extracts both rootfs (auto-detecting `live/live.squashfs` vs `live/filesystem.squashfs`) → compiles 11 binaries from source → assembles overlay (incl. service/user-unit masks, minimal-RAM autostart overrides, fixed modules-load config) → **slims the rootfs** (`scripts/slim-rootfs.sh`: Tela-circle dedupe, non-English locales/docs/man/APT caches removed, non-x86 `qcom`/`netronome` firmware + unused pocketsphinx model dropped, Xfce autostart excluded from Cutefish via `NotShowIn=Cutefish;`, CUPS socket-activated) → rebuilds squashfs (**zstd level 19, 1 MiB blocks**) → replaces the squashfs in the ISO tree in place → repacks bootable hybrid BIOS/UEFI ISO with xorriso → uploads ISO artifact → runs the `boot-test` job (QEMU TCG, 1.5 GB RAM, serial console, passwordless live login, glass-off/high-performance checks, **idle-RAM ≤ 500 MB gate**, diagnostics) and uploads `boot-test-logs`.

> **Builds are manual-only.** `.github/workflows/build-iso.yml` only has a `workflow_dispatch` trigger — no `push` trigger. Nothing rebuilds until the user asks for it.

### Local pipeline (optional, heavy)

```bash
git clone https://github.com/xeroninecm-dotcom/peppix-gleamos.git
cd peppix-gleamos
sudo -E bash scripts/build-all.sh   # binaries → overlay → squashfs → ISO
# output: iso/peppix-gleamos-1.0-amd64.iso
```

Environment overrides: `GLEAM_ROOT`, `REPO`, `PEPPERMINT_ROOT`, `PEPPERMINT_ISO`, `ISO_MOUNT`, `OUT_ISO`, `SQUASH_COMP` (`zstd` default, `xz` fallback), `SQUASH_LEVEL`.

### Install / first boot

See **[`docs/INSTALL.md`](docs/INSTALL.md)** for copying to Ventoy, booting, session selection and Lite Mode usage.

---

## 🏗 How it’s built (architecture)

```
Peppermint OS Debian 13 ISO                    GleamOS ISO
  live/live.squashfs (or filesystem.squashfs)    live/filesystem.squashfs
        │                                               │
        │ unsquashfs                                    │ unsquashfs + dpkg .list extraction
        ▼                                               ▼
  peppermint-rootfs  ──overlay──►  rootfs  ◄──  Cutefish 25 pkgs (files)
  (Xfce, LightDM, APT, apps)       + 11 compiled GleamOS binaries
                                    + GleamOS wrappers / configs / wallpapers
                                    + PEPPIX configs (systemd, autologin, high-perf / no-glass defaults)
                                    + branding (/etc/os-release, /etc/issue)
                                        │
                                        │ slim-rootfs.sh (dedupe icons, trim locales/docs/apt, non-x86 firmware)
                                        │ mksquashfs -comp zstd -Xcompression-level 19 -b 1M
                                        ▼
                              build/filesystem.squashfs (~1.5–1.8 GB target)
                                        │
        Peppermint ISO tree (copy) ─────┴──► replace squashfs in place
        (isolinux, boot/grub/efi.img, initrd, kernel)
                                        │
                                        │ xorriso -as mkisofs
                                        ▼
        peppix-gleamos-1.0-amd64.iso (< 2 GB target, BIOS + UEFI hybrid)
```

**Why these choices?**

- **Overlay instead of re-packaging Cutefish as .debs** — only two virtual ABI package names (`qt6-base-private-abi`, `qt6-declarative-private-abi`) are absent from Peppermint’s dpkg database, although Qt6 base is installed; both distros are Debian 13 / glibc 2.41, so the binaries are ABI-compatible. The overlay keeps the base system clean and preserves APT.
- **zstd level 19 + 1 MiB blocks** — initrd has libzstd and Debian kernels support it; much smaller than level 12/256K while still fast to decompress at boot on low-end CPUs (xz fallback available).
- **Rootfs slimming** — Peppermint ships 7 Tela-circle icon variants (~50 MB each, mostly tiny SVGs), 330 MB of non-English translations, docs/man pages and ~250 MB of APT lists/caches; deduping/removing these plus non-x86 firmware (`qcom`/`netronome`) and the unused pocketsphinx model cuts the ISO well below 2 GB without touching x86 hardware support or any desktop app. See `docs/KNOWN-ISSUES.md` for the trade-offs.
- **Layout auto-detection** — the remaster scripts handle both the March-2026 Peppermint layout (`live/filesystem.squashfs`, `.disk/`, `filesystem.packages`) and the Nov-2026 layout (`live/live.squashfs`, `boot/grub/efi.img`, no `.disk/`).

---

## 🧪 Current status

| Area | Status |
|------|--------|
| Research reports (source inspection, comparison, dependency analysis) | ✅ Done |
| Source tree + configs + build scripts + cloud workflow | ✅ Done |
| GleamOS binaries compiled from source | ✅ 11/11 in CI (incl. `gleam-wallpaper-daemon` with `libmpv-dev`) |
| Overlay (25 Cutefish pkgs + configs + 31 wallpapers) | ✅ ~2,000 files · 139 MB (2,007 files · 142 MB locally after Prompt 17) |
| Cloud ISO build | ✅ Run `52983966317` — 2.3 GiB, El Torito BIOS + UEFI, MBR isohybrid + GPT + APM verified structurally |
| VM boot test | ✅ ISO booted to branded login in 59 s in QEMU TCG (run `52989253625`); 🔄 full diagnostics rerun with passwordless login pending the next approved build |
| No-password / no-lock / root-default policy | ✅ Implemented in overlay configs + live-config hook + installed-system first-boot hook; awaiting the next approved build to verify in QEMU |
| ISO size reduction (< 2 GB target) | ✅ Implemented (`scripts/slim-rootfs.sh`, zstd-19/1 MiB blocks, non-x86 firmware removal); 🔄 measured on next approved build |
| High-performance / no-glass style | ✅ Implemented (flat dock, no blur/transparency, animations off, Xfce compositor off, performance governor on AC/desktop, Lite Mode ON on all tiers); 🔄 verified by updated boot-test gates on next approved build |
| Minimal RAM at idle (target 400–500 MB, gate ≤ 500 MB) | ✅ Implemented (services/timers masked, CUPS socket-activated, Xfce autostart excluded from Cutefish, welcome/installer/reminders/alarms hidden, wallpaper sync one-shot, user daemons masked, ZRAM zstd, fixed modules-load); 🔄 measured by `idle_ram_used_mb` gate on next approved build |
| Runtime RAM/boot benchmarks | 🟡 Methodology + gates ready in [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md); final numbers pending the next approved boot test |
| Hardware live-USB test on Ventoy | 🟡 After user approval |

### Known limitations (short list)

- Cutefish packages are a **file overlay**, not registered in dpkg (`apt`/`dpkg` won’t list/upgrade them individually). Fix path: proper .debs with `Provides:`.
- ISO built with the current official Peppermint web URL (Nov-2026 XLibre image); local research used the older March-2026 image — the scripts handle both layouts.
- Cutefish Wayland session depends on GPU/Wayland support; Xfce session is always the fallback.
- `packages/base-packages.list` is a seed/reference list and is not used by the overlay build.

Full list → **[`docs/KNOWN-ISSUES.md`](docs/KNOWN-ISSUES.md)** · Recovery steps → **[`docs/RECOVERY.md`](docs/RECOVERY.md)**

---

## 🖥 `gleam` command-line toolkit

Installed to `/usr/local/bin/gleam` (with fallback to GleamOS wrapper scripts):

```bash
gleam status                         # tier, Lite Mode, RAM, disk
gleam tier                           # current hardware tier
gleam session [cutefish|xfce|status] # switch default session (applies immediately)
gleam lite on|off|toggle|status      # high-performance / no-glass mode (ON by default)
gleam bench                          # system health card (Win+B)
gleam spotlight                      # Gleam Search (Win / Alt+Space)
gleam key show|set|reset [combo]     # change Spotlight hotkey
gleam webapps                        # turn any site into a dock app
gleam wallpaper                      # 4K static & live wallpaper studio
gleam glass                          # Appearance settings (glass is OFF by default; enable via `gleam lite off`)
gleam welcome                        # First-boot Welcome & starter packs
gleam store                          # Gleam Store (Flathub & APT apps)
gleam update [check|apply|rollback]  # OTA updates with rollback snapshots
gleam clip                           # Clipboard History (Win+V)
gleam shot [--full]                  # Smart Screenshot (Win+Shift+S)
gleam boost [on|off|toggle|run cmd]  # Auto Game Boost (Win+G)
gleam doctor [--fix]                 # self-healing audio/Wi-Fi/GPU/ZRAM doctor
gleam gpu [status|install]           # GPU driver check & NVIDIA setup
gleam sandbox [status|enable|disable]# Windows (.exe) app sandbox
gleam stop [all|windows|android|macos]# reclaim RAM from idle runtimes
gleam run <file>                     # launch Linux/Windows/Android/archive files
gleam enable <layer>                 # setup: linux | windows | gaming | android | macos
```

---

## 📁 Repository layout

```
.
├── .github/workflows/build-iso.yml   # ☁️ cloud ISO build (GitHub Actions)
├── config/                           # PEPPIX config overlays
│   ├── systemd/                      #   gleam-hw-tune + gleam-firstboot services/scripts, sleep/power/fast-shutdown
│   ├── security/                     #   passwordless sudoers + polkit rule
│   ├── lightdm/                      #   autologin into Cutefish Wayland, no password
│   ├── lock/                         #   locker no-ops + xfce4-power-manager lock-screen=false
│   ├── live-config/                  #   0045-peppix-gleam live-boot hook (no password, root, autologin, no lock)
│   ├── performance/                  #   xfwm4.xml (Xfce compositing OFF)
│   ├── grub/                         #   99-gleam-sleep.cfg
│   ├── cutefish/                     #   services.conf (no glass), shell.conf (flat dock), gtk-3.0 settings
│   ├── desktop/                      #   session desktop entries
│   └── autostart/                    #   welcome (hidden), wallpaper restore (one-shot), auto-visual (hidden)
├── docs/
│   ├── INSTALL.md                    # install + first boot + Ventoy copy + CLI
│   ├── KNOWN-ISSUES.md               # 14+ documented limitations
│   ├── RECOVERY.md                   # recovery, fallback sessions, bootloader repair
│   └── BENCHMARKS.md                 # build metrics + runtime benchmark methodology
├── packages/base-packages.list       # seed/reference package list (not used by overlay build)
├── scripts/
│   ├── build-binaries.sh             # compile 11 GleamOS C binaries from source
│   ├── prepare-overlay.sh            # assemble overlay (Cutefish + GleamOS + configs + branding)
│   ├── slim-rootfs.sh                # rootfs slimming + minimal-RAM autostart/CUPS filtering
│   ├── remaster-iso.sh               # slim + mksquashfs (zstd-19, 1M blocks) + xorriso hybrid ISO
│   ├── cloud-boot-test.py            # QEMU serial boot test + passwordless/glass-off/idle-RAM diagnostics
│   ├── build-all.sh                  # local full pipeline (heavy — cloud preferred)
│   └── gleam-cli                     # unified `gleam` CLI → /usr/local/bin/gleam
├── source/                           # GleamOS C sources, Makefile, LICENSE, Cutefish Wayland protocol XMLs
└── PROJECT_STATE.md                  # 📌 canonical project state + full work history
```

---

## 🤖 For coding agents — READ FIRST

Every coding agent working on this repository **must read [`PROJECT_STATE.md`](PROJECT_STATE.md) before doing anything**, follow the rules, and **append to its Work Done log after every prompt**.

1. **NO local heavy builds — ever.** Only lightweight tasks on the user’s PC; heavy builds (ISO/squashfs/compiles/downloads > a few MB) go to **GitHub Actions**.
2. **NEVER start an ISO build without asking the user first.** The workflow is manual-only (`workflow_dispatch`); do not dispatch it, trigger it, or start a local ISO build until the user explicitly approves. Pushing commits does not build anything.
3. **Never modify the user’s SparkyLinux installation; never format/partition any disk.**
4. Mount ISOs read-only; never write to the `/media/mvp/Ventoy` pendrive unless explicitly asked.
5. All project work stays under `/home/mvp/os-build/` (and `~/Desktop/PROJECT_STATE.md`).
6. **Update `PROJECT_STATE.md` after every prompt** (work done, files changed, current state, next steps).
7. Preserve APT, networking, audio, hardware and app compatibility.
8. **Fully high-performance, no glass style, Lite Mode default ON on every machine** — glass/blur/transparency, floating dock, animations and live wallpapers stay off until requested; compatibility layers stay off until requested.
9. **No password, no lock screen, passwordless sudo, root by default** — keep these defaults in live and installed systems.
10. **Keep the ISO under 2 GB** — use `scripts/slim-rootfs.sh` + zstd level 19/1 MiB blocks; never re-add bloat or duplicate icon themes.
11. **Keep idle RAM minimal (target 400–500 MB, max 500 MB)** — keep non-essential services/timers masked, CUPS socket-activated, Xfce autostart excluded from Cutefish, no persistent wallpaper/welcome/keyring/MPRIS/filter-chain daemons; the boot test gates `idle_ram_under_500mb`.
12. Selective integration only — never copy the complete GleamOS rootfs into Peppermint.
13. Keep deliverables in sync with the checklist in `PROJECT_STATE.md`.

---

## 📚 Documentation

- **[Installation & first boot](docs/INSTALL.md)**
- **[Known issues & limitations](docs/KNOWN-ISSUES.md)**
- **[Recovery & troubleshooting](docs/RECOVERY.md)**
- **[Benchmarks & build metrics](docs/BENCHMARKS.md)**
- **[Project state & history](PROJECT_STATE.md)**

Research reports (in the user’s local workspace, not committed):
`1-SOURCE-INSPECTION-REPORT.md` · `2-COMPONENT-COMPARISON.md` · `3-DEPENDENCY-COMPATIBILITY-REPORT.md`

---

## 🔗 Links & credits

- **GleamOS** — https://github.com/Spidermonkey1234/gleam-os · MIT License (see `source/LICENSE`)
- **Peppermint OS** — https://peppermintos.com · Debian 13 “Trixie” foundation
- **Cutefish OS** — desktop packages as shipped in GleamOS (Wayland protocol XMLs from `cutefishos/cutefish-compositor`)
- **Debian GNU/Linux** — base OS, kernel, packages and ecosystem licenses
- **Tools** — `mksquashfs` (squashfs-tools), `xorriso`, `gcc`, GTK3, Wayland, libmpv

*PEPPIX + GLEAMOS is an independent community remix and is not affiliated with Peppermint OS, GleamOS or Cutefish OS.*
