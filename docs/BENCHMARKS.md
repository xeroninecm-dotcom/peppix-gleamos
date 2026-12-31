# BENCHMARKS — RAM & BOOT

Status: 2026-12-31 — cloud ISO built (run `52983966317`, 2.42 GB / 2.25 GiB) and QEMU boot test reached the branded login prompt in **59.1 s** (TCG, 1536 MB, run `52989253625`). Full post-login RAM benchmarks are **pending the next approved build**, which will validate the Prompt 17 no-password/no-lock policy, the Prompt 18 slimming + high-performance/no-glass changes (target ISO < 2 GB) and the Prompt 19 minimal-RAM tuning (**target idle RAM 400–500 MB, hard gate ≤ 500 MB**; builds are manual-only).

### Prompt 19 idle-RAM target (pending next approved build)

Idle RAM is measured as `MemTotal − MemAvailable` from `/proc/meminfo` in the booted Cutefish Wayland session, after the compositor is confirmed running and ~35 s of settle time; the cloud boot test gates `idle_ram_under_500mb` and reports `idle_total_mb`, `idle_used_mb`, `idle_available_mb`, `free -m`, top-RSS processes, `swapon --show` and `zramctl`. In QEMU (1536 MB, TCG) the guest's baseline includes the kernel and initramfs, so the figure is comparable to a 1.5–2 GB VM/host machine. The gate is expected to be validated on the next approved build; optimizations are listed in `README.md` ("Minimal-RAM tuning") and trade-offs in `docs/KNOWN-ISSUES.md` #18.

### Prompt 18 ISO-size targets (pending next approved build)

| Item | Before (run `52983966317` / `52989253625`) | Target after slimming |
|------|--------------------------------------------|------------------------|
| Final ISO | 2,420,817,920 B (2.25 GiB) | **≤ 2,000,000,000 B (< 2 GB)** |
| Squashfs compression | zstd level 12, 256K block | zstd level 19, 1 MiB block |
| Rootfs slimming | none | Tela-circle dedupe, non-English locales, docs/man, APT caches, `qcom`+`netronome` firmware, pocketsphinx speech model removed |
| Lite Mode default | ≤ 4 GB / VM tiers only | ON on every tier (no glass style) |

## 1. Build-side metrics (measured locally)

| Metric | Value |
|--------|-------|
| Build machine | Intel Celeron N3060 @ 1.60 GHz, 2 cores, 3.7 GB RAM, VT-x/KVM |
| Host OS (SparkyLinux) RAM at measurement time | ~1.5 GB used / ~2.2 GB available (free -h during session) |
| GleamOS native binaries compiled from source | 10 of 11 (all successful) |
| Prebuilt fallback binary | `gleam-wallpaper-daemon` (missing libmpv dev headers locally) |
| Binary sizes (stripped) | gleamd 27,200 B; cf-spotlight-ui 41,112 B; gleam-glass-ui 43,976 B; gleam-store-ui 48,048 B; gleam-update-ui 27,512 B; gleam-webapps-ui 35,800 B; gleam-boot-ui 27,432 B; gleam-bench-ui 31,568 B; gleam-welcome-ui 27,360 B; gleam-wallpaper-ui 44,168 B; gleam-wallpaper-daemon 40,072 B |
| Overlay assembled | 1,995 files, **142 MB** (3,309 Cutefish file entries copied from 25 packages + binaries + configs + 66 MB wallpapers) |
| Peppermint extracted rootfs | 76,548 files, 1,374 binaries in `/usr/bin` |
| Peppermint ISO | 1,852,153,856 B squashfs (xz) originally; ~1.7 GB ISO |
| Source/research footprint | GleamOS repo clone ~small; extracted GleamOS root 5.1 GB; research docs — written |

### Cloud build metrics (GitHub Actions, run `52983966317` / `52989253625`)

| Metric | Value |
|--------|-------|
| Squashfs rebuilt (zstd, level 12, 256K block) | 2,230,276,096 B (~2.1 GiB) |
| Final hybrid ISO (BIOS + UEFI) | 2,420,817,920 B (~2.25 GiB) |
| Boot to login prompt (QEMU TCG, 1536 MB, 2 vCPU, serial console) | **59.1 s** (run `52989253625`) |
| Boot target reached | LightDM login prompt with `PEPPIX + GLEAMOS 1.0 PepOS-Live ttyS0` branding; `live-config.service` and `gleam-hw-tune.service` OK |

## 2. Runtime benchmark methodology (to run after ISO is built)

All measurements must be done in a VM **or** live USB; never modify disks.

### VM configuration (matches 4 GB target class)
```bash
qemu-system-x86_64 -enable-kvm -m 1536 -smp 2 -cdrom peppix-gleamos-1.0-amd64.iso
```
Deliverable numbers to record:

| Metric | How to measure | Target / expectation |
|--------|----------------|----------------------|
| Idle RAM (Xfce session) | `free -m` / `/proc/meminfo` after 2 min idle | ≤ 500 MB (target 400–500 MB) |
| Idle RAM (Cutefish session, default no-glass/Lite Mode) | `/proc/meminfo` `MemTotal − MemAvailable` after compositor running + 35 s settle | **400–500 MB (hard gate ≤ 500 MB)** |
| Idle RAM (Cutefish session, glass on `gleam lite off`) | `/proc/meminfo` | opt-in only; expected higher |
| ZRAM | `zramctl`, `swapon --show` | `/dev/zram0` zstd, half of RAM (max 2 GiB), priority 100 |
| Masked units inactive | `systemctl is-active` | avahi-daemon, cups-browsed, ModemManager, cron, smartmontools, lm-sensors, cups.service = `inactive` |
| Autostart helpers in Cutefish | `pgrep -af` | none of xfsettingsd, xfce4-power-manager, xfce4-notifyd, xfce4-clipman, nm-applet, xiccd, pulseaudio, print-applet, polkit-mate; no gleam-welcome/wallpaper sync/gcr/keyring/mpris-proxy/pipewire filter-chain |
| `gleamd` RSS | `ps -o rss= -C gleamd` | ~1.5 MB |
| Tier detected | `cat /run/gleam-tier` | `vm-fast` in VM, `legacy-gpu` on ≤4 GB host |
| Lite Mode state | `gleam lite status` | `ON` on ≤4 GB |
| Cold boot to LightDM | stopwatch / `systemd-analyze` | not yet measured |
| Cold boot to desktop | stopwatch / `systemd-analyze` | not yet measured |
| Squashfs size | `stat -c %s iso/live/filesystem.squashfs` | ~2 GB class |

### Commands to run inside live session
```bash
cat /run/gleam-tier
gleam lite status
free -m
ps -o rss=,comm= -C gleamd
systemd-analyze
systemd-analyze blame | head -20
zramctl 2>/dev/null || true
```

## 3. Placeholder results table (fill after cloud build + VM boot)

| Date | Image (sha256 short) | Session / Tier | Idle RAM | Boot to greeter | Boot to desktop | Notes |
|------|----------------------|----------------|----------|-----------------|-----------------|-------|
| 2026-12-31 | run `52989253625` | login prompt (VM, TCG) | pending | 59.1 s | pending | booted to branded login; login creds wrong (`peplive` fixed); no post-login diagnostics |
| — | next approved build | Cutefish Lite (VM) | pending (gate ≤ 500 MB) | pending | pending | validates Prompts 17+18+19; waits for user approval (Rule 2) |
