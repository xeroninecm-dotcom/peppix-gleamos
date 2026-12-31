# PEPPIX + GLEAMOS — PROJECT STATE & AGENT HANDBOOK

> **READ THIS FILE FIRST.** Every coding agent working on this project must read this file before doing anything, follow the rules below, and update the "Work Done" section after every prompt/task.

**Last updated:** 2026-12-31 (Prompt 19: minimal idle RAM consumption — target 400–500 MB, hard max 500 MB)

---

## 0. RULES FOR ALL CODING AGENTS (READ FIRST)

1. **NO LOCAL HEAVY BUILDS — EVER.** Do **not** build anything locally on this machine beyond lightweight / trivial checks that are possible on the device (small compiles of single files, config edits, reading/mounting files, quick tests). Any big build (ISO build, full package builds, heavy compiles, full squashfs compression, large downloads) must be done in **GitHub Actions cloud workflows** — not on this PC. If a build is needed, write/prepare the workflow or scripts so the user can run it on GitHub Actions.
2. **NEVER START AN ISO BUILD WITHOUT ASKING THE USER FIRST.** The workflow is **manual-only** (`workflow_dispatch`; no `push` trigger). Do not dispatch it, trigger it, or start a local ISO build until the user explicitly approves. Pushing commits must not build anything. Ask first, wait for the answer, then build.
3. **Never modify the user's existing SparkyLinux installation** and **never format, partition, or repartition any disk/drive.**
4. **Mount ISOs read-only** (`-o loop,ro`) and never write to `/media/mvp/Ventoy` unless the user explicitly asks (e.g. to copy the final ISO).
5. **All project work lives under `/home/mvp/os-build/`** (source tree, extracted roots, build outputs, research docs). Do not scatter files elsewhere.
6. **Update this file (`/home/mvp/Desktop/PROJECT_STATE.md`) after every prompt/work item is done:** append what was done, files created/changed, current state, and next steps.
7. Preserve normal Linux functionality when building: APT, networking, audio, hardware support, application compatibility.
8. **Fully high-performance OS + no glass style (Prompt 18)** — **Lite Mode ON by default on every machine/tier** (not just ≤ 4 GB): no glass/blur/transparency, flat non-floating dock, no icon magnification, no minimize animation, GTK animations off, Xfce compositing off, live wallpapers paused, performance CPU governor on AC/desktop; optional compatibility layers stay off until requested. Glass can be re-enabled only by explicit user opt-in (`gleam lite off`).
9. **No password, no lock screen, passwordless sudo, root by default** — the OS must not ask for a password at login/boot, must have no lock screen, and must give passwordless `sudo` + enabled `root` by default (live and installed systems).
10. **Keep the ISO compact — target under 2 GB** (`scripts/slim-rootfs.sh` + zstd level 19 + 1 MiB blocks). Do not re-add duplicate icon themes, non-English locales, docs/man, APT caches or non-x86 firmware.
11. **Keep idle RAM minimal — target 400–500 MB, hard max 500 MB (Prompt 19)** — keep non-essential services/timers masked, CUPS socket-activated, Xfce/X11 autostart helpers excluded from the Cutefish session, welcome/installer/reminder/alarm autostart hidden, wallpaper restore one-shot (no persistent wallpaper/keyring/MPRIS/filter-chain daemons), and ZRAM configured; `idle_ram_used_mb ≤ 500` is a gating boot-test check. Do not re-add background daemons; trade-offs must stay documented in `docs/KNOWN-ISSUES.md` #18.
12. Do not copy the complete GleamOS root filesystem into the Peppermint base — selectively integrate compatible components and build Debian packages where possible.
13. Keep deliverables in sync with the checklist in section 7.

---

## 1. PROJECT OVERVIEW

**Goal:** Build a custom Linux distribution **"PEPPIX + GLEAMOS"**:
- **Foundation:** Peppermint OS (Debian-based, Xfce desktop) — from local ISO.
- **Selectively integrate** GleamOS components from the real GitHub project: **https://github.com/Spidermonkey1234/gleam-os** (NOT LimeOS).
- **Target hardware:** user's PC with **4 GB RAM** class (actual build machine: Intel Celeron N3060, 3.7 GB RAM).
- **System defaults (Prompt 17):** no password required anywhere, no lock screen, autologin into Cutefish Wayland, passwordless `sudo`, `root` enabled by default (empty password, `/bin/bash`); dual session switchable via `gleam session xfce|cutefish`.
- **Performance & size targets (Prompt 18):** ISO **< 2 GB** (slimmed rootfs + zstd-19/1 MiB squashfs); **no glass style** (flat Cutefish surfaces/dock, no blur/transparency, animations off, Xfce compositor off); **Lite Mode ON on every tier**, persistent opt-out via `gleam lite off`; performance governor on AC/desktop.
- **Minimal idle RAM target (Prompt 19):** **400–500 MB idle max** (`MemTotal − MemAvailable` in Cutefish Wayland after desktop settles; gating check `idle_ram_under_500mb`), without breaking desktop, networking, audio, printing, hardware support or recoverability.
- **Priority GleamOS components (1–10):**
  1. Cutefish desktop integration
  2. Gleam Dock and desktop appearance
  3. Gleam Spotlight
  4. Gleam Wallpaper Studio
  5. Gleam Update
  6. Gleam Clipboard History
  7. Gleam Web Apps
  8. Gleam Welcome
  9. Gleam system health utilities
  10. Gleam high-performance Lite Mode (default ON on every tier; no glass style; ≤ 4 GB tiers get extra ZRAM/swap)

**Hardware of build machine:**
- CPU: Intel Celeron N3060 @ 1.60 GHz, 2 cores / 2 threads (VT-x + KVM available)
- RAM: 3.7 GB total (~2.2 GB available)
- Disk: ~119 GB internal (≈ 65+ GB free during work), Ventoy pendrive 29.2 GB mounted at `/media/mvp/Ventoy`
- OS on PC: SparkyLinux (user's existing installation — DO NOT MODIFY)

**ISOs available (on Ventoy pendrive `/media/mvp/Ventoy`, plus Peppermint ISO also on Desktop):**
- `PeppermintOS-Debian-64.iso` (foundation; also at `/home/mvp/Desktop/PeppermintOS-Debian-64.iso`)
- `gleam-os-1.2.8-amd64.iso`
- `archlinux-2026.12.01-x86_64.iso`
- `BetelgeuseOS-1.1.0.iso`
- `sparkylinux-8.4-x86_64-xfce.iso`
- `en_windows_7_ultimate_with_sp1_x64_dvd_u_677332.iso`
- `Win10_22H2_EnglishInternational_x64v1.iso`

---

## 2. WORK DONE — FULL HISTORY (BEGINNING TO END)

### Prompt 1 — Check OS ISOs on PC and drive
- Listed `/home/mvp/Desktop`: found `PeppermintOS-Debian-64.iso` (1.7 GB, bootable ISO 9660 PeppermintOS).
- Checked block devices (`lsblk`): internal disk `/dev/sda` (SparkyLinux install: `/boot/efi` + `/` ext4), pendrive `/dev/sdb` (29.2 GB) mounted at `/media/mvp/Ventoy` (exFAT, Ventoy layout).
- Listed 7 ISOs on the Ventoy pendrive (see section 1).

### Prompt 2 — Asked about building own OS from best features
- Explained realistically: cannot "merge" ISOs; can remaster an existing distro or build from scratch.
- Compared features of each ISO (Peppermint = lightweight Debian/Xfce/cloud; Sparky = Debian/Xfce; Arch = rolling/AUR/pacman; Windows ISOs = visual inspiration only, cannot merge into Linux).
- Recommended remastering Peppermint/Sparky with Cubic or `live-build`; gave steps.

### Prompt 3 — "plan"
- Produced a 7-phase plan: Recon/Setup → Choose base & tool → Feature borrowing → Build custom ISO → Branding → VM test → Deploy to Ventoy → Maintain.
- Included inspection commands and feature-mapping table.

### Prompt 4 — "is it all possible on my hardware system"
- Checked hardware: Celeron N3060 (2 cores), 3.7 GB RAM (~2.2 GB available), 78 GB free disk at the time, VT-x + KVM available.
- Conclusion: Yes, possible; builds slow; use Lite remastering (Debian base), not Arch/LFS source builds; keep VM test RAM ≤ 1.5 GB.

### Prompt 5 — Wanted UI like GleamOS + power features of Peppermint
- Mounted `gleam-os-1.2.8-amd64.iso` → `/mnt/gleam` and Peppermint ISO → `/mnt/peppermint` (read-only).
- Extracted GleamOS squashfs to `/home/mvp/os-build/gleam-root/` (5.1 GB, succeeded).
- Extracted Peppermint squashfs to `/home/mvp/os-build/peppermint-root/` (76,548 files, 1,374 binaries in `/usr/bin`; extraction was interrupted twice, later completed).
- Discovered GleamOS uses Cutefish Flow desktop, custom Gleam power/systemd configs; Peppermint uses Xfce4 + Plank + LightDM.
- Gave combined UI+power plan and copy commands.

### Prompt 6 — CORRECTED REQUIREMENTS: PEPPIX + GLEAMOS
User corrected: visual reference is the actual GleamOS GitHub repo, not LimeOS. Requested:
- clone/inspect https://github.com/Spidermonkey1234/gleam-os (`src/`, `system/`, `scripts/`, `assets/`, `docs/`, `README.md`, `LICENSE`);
- inspect local Peppermint OS ISO;
- integrate prioritized GleamOS components 1–10 (see section 1);
- build compatible Debian packages where possible;
- 4 GB RAM target; Lite Mode default on low-end hardware; disable live wallpapers, heavy transparency, optional compatibility layers until requested;
- preserve APT, networking, audio, hardware support, app compatibility;
- deliverables 1–9 (see checklist);
- **Start with research and analysis. No destructive changes. Do not modify SparkyLinux or format any disk.**

Work done in response:
- Cloned repo into `/home/mvp/os-build/research/gleam-os-repo/`.
- Read `README.md`, `src/Makefile`, `scripts/build-all-binaries.sh`, `system/usr/libexec/cutefish-compat/gleam-hw-tune.sh`, `system/usr/bin/gleam`, source headers of key C files, system configs (`sleep.conf.d`, `services.conf`, `gtk-3.0/settings.ini`).
- Inspected Peppermint extracted rootfs: Xfce4, Plank, LightDM, Tela-circle icons, Calamares installer, btop, Plank desktop; no Ice app found in extracted filesystem (may be post-install package).
- Wrote delivery docs under `/home/mvp/os-build/research/`:
  - `1-SOURCE-INSPECTION-REPORT.md`
  - `2-COMPONENT-COMPARISON.md`
  - `3-DEPENDENCY-COMPATIBILITY-REPORT.md`
- Created custom distro source tree `/home/mvp/os-build/peppix-gleam/` with:
  - `packages/base-packages.list`
  - `config/systemd/{gleam-hw-tune.service, gleam-hw-tune.sh (modified: ≤4 GB RAM forces Lite Mode tier), 10-gleam-sleep.conf, 10-gleam-power.conf, 10-gleam-fast-shutdown.conf}`
  - `config/grub/99-gleam-sleep.cfg`
  - `config/cutefish/{services.conf, gtk-3.0-settings.ini}` (Lite Mode defaults: ReduceTransparency=true, Cutefish icons)
  - `config/desktop/{cutefish.desktop, xfce.desktop}`
  - `config/autostart/{gleam-welcome.desktop, gleam-wallpaper-sync.desktop, gleam-auto-visual.desktop}`
  - `scripts/gleam-cli` (unified CLI with status/tier/lite/bench/webapps/wallpaper/welcome/spotlight/store/update/doctor/etc.)
- Verified dependency analysis: Peppermint base is Debian 13.8 (Trixie), same glibc 2.41 as GleamOS; of 25 Cutefish packages only missing direct deps in Peppermint are virtual ABI packages (`qt6-base-private-abi`, `qt6-declarative-private-abi`) — Qt6 base is installed, so binaries are compatible.
- Fetched Cutefish Wayland protocol XMLs (not in GleamOS repo, obtained from `cutefishos/cutefish-compositor` GitHub):
  - `cutefish-shell-v1.xml`, `cutefish-surface-blur-v1.xml`, `cutefish-window-hints-v1.xml` → `/home/mvp/os-build/peppix-gleam/source/protocols/`
- Copied GleamOS `src/*.c` + `LICENSE` + `Makefile` into `/home/mvp/os-build/peppix-gleam/source/`.
- Wrote build scripts under `/home/mvp/os-build/peppix-gleam/scripts/`:
  - `build-binaries.sh` — compiles GleamOS native C binaries from source against host GTK3/gio/Wayland dev libs (no host package installs). Falls back to prebuilt `gleam-wallpaper-daemon` + bundled `libmpv.so.2` from extracted GleamOS root only when libmpv dev headers are missing (they are missing on host).
  - `prepare-overlay.sh` — assembles overlay tree (`build/overlay/`): copies 25 Cutefish desktop packages from extracted GleamOS root via dpkg `.list` file lists; installs compiled binaries into `usr/libexec/cutefish-compat/`; copies GleamOS wrapper scripts & compat helpers; installs PEPPIX config overlays (systemd, autostart, skel, grub, banners); copies GleamOS wallpapers (`/usr/share/backgrounds/cutefishos`), `/usr/share/gleam`, `/etc/gleam`, cutefish xdg configs, fonts, session files, system tuning files; sets custom `/etc/os-release` branding "PEPPIX + GLEAMOS".
  - `remaster-iso.sh` — copies Peppermint rootfs to `build/rootfs/`, applies overlay, rebuilds squashfs (zstd, level 12, 256K block), builds ISO tree from `/mnt/peppermint`, replaces `live/filesystem.squashfs`, refreshes `live/filesystem.packages` + `.disk/info` + `sha512sum.txt`, rebuilds bootable hybrid ISO (BIOS + UEFI) via `xorriso` using MBR code extracted from original Peppermint ISO; output `iso/peppix-gleamos-1.0-amd64.iso`.
  - `build-all.sh` — orchestrates the above 3 scripts.
- Ran `build-binaries.sh`: **SUCCESS** — 11 binaries produced in `/home/mvp/os-build/peppix-gleam/build/bin/`:
  - Compiled from source (10): `gleamd` 27200 B, `cf-spotlight-ui` 41112 B, `gleam-glass-ui` 43976 B, `gleam-store-ui` 48048 B, `gleam-update-ui` 27512 B, `gleam-webapps-ui` 35800 B, `gleam-boot-ui` 27432 B, `gleam-bench-ui` 31568 B, `gleam-welcome-ui` 27360 B, `gleam-wallpaper-ui` 44168 B.
  - Prebuilt fallback (1): `gleam-wallpaper-daemon` 40072 B (from extracted GleamOS 1.2.8 root, because `libmpv` dev headers are missing on host; `libmpv.so.2*` bundled in `build/fallback-libs/`).
  - Note: first attempt failed for `gleam-wallpaper-ui` due to unnecessary protocol C files in compile command; fixed by removing them (upstream compile doesn't use them).
- Started `prepare-overlay.sh` — **was running in background at the time this file was written** (shell id `sh_2cc78fc91001naF0yc5C36jvxO`). `build/overlay/` folder had been created. **NOT yet run:** `remaster-iso.sh` / ISO build.

### Prompt 7 — Create this file
- Created `/home/mvp/Desktop/PROJECT_STATE.md` (this file) with rules, full work history, current state, and deliverable checklist.
- Also encodes the new first rule: no local heavy builds; big builds via GitHub Actions.

### Prompt 8 — Continuation (user sent ".")
- Found the background `prepare-overlay.sh` still running and copying `/usr/share` recursively → killed it (exit 143). Root cause: dpkg `.list` files contain directory entries (`/etc`, `/usr`, `/usr/bin`, `/usr/lib`, `/usr/share`) and `cp -a --parents` copied those dirs recursively, pulling huge parts of GleamOS rootfs (wrong; violates selective-integration rule).
- Fixed `scripts/prepare-overlay.sh`: skip directory entries (`[[ -d ... && ! -L ... ]] && continue`), only copy regular files/symlinks, `mkdir -p` parents, then `cp -a --parents`. Removed corrupted overlay and re-ran.
- Re-ran `prepare-overlay.sh` successfully: **overlay ready — 1,995 files, 142 MB**; 3,309 file entries copied from 25 Cutefish packages; binaries installed to `usr/libexec/cutefish-compat/`; wrappers, compat scripts, PEPPIX configs, wallpapers (66 MB), `/etc/gleam`, fonts, system tuning files, branding (`/etc/os-release`, `/etc/issue`) all in overlay.
- Made `scripts/remaster-iso.sh` cloud-friendly: added `ISO_MOUNT` env var (default `/mnt/peppermint`) and used it instead of hardcoded `/mnt/peppermint`.
- Created GitHub Actions cloud build workflow: `peppix-gleam/.github/workflows/build-iso.yml`
  - `workflow_dispatch` inputs `peppermint_iso_url` (default `https://sourceforge.net/projects/peppermintos/files/isos/XFCE/peppermint_debian-amd64.iso/download`) and `gleamos_iso_url` (default `https://github.com/Spidermonkey1234/gleam-os/releases/download/v1.3.0/gleam-os-1.3.0-amd64.iso` — latest release per GitHub API at time of writing is v1.3.0).
  - Also triggers on push to `main` for paths scripts/config/source/workflow.
  - Steps: apt deps (incl. `libmpv-dev`, `squashfs-tools`, `xorriso`), clone GleamOS repo, download ISOs, mount, unsquashfs both, run `build-binaries.sh`, `prepare-overlay.sh`, `remaster-iso.sh`, generate `SHA256SUMS.txt` + `BUILD-METRICS.txt`, upload artifact `peppix-gleamos-1.0-amd64-iso` (14-day retention).
- Wrote remaining docs under `peppix-gleam/docs/`:
  - `INSTALL.md` (cloud build → download artifact → Ventoy copy → live boot → Lite Mode table → CLI usage)
  - `KNOWN-ISSUES.md` (14 items incl. overlay not dpkg-registered, prebuilt daemon fallback, zstd choice, unvalidated package list, Plymouth not activated, LightDM kept)
  - `RECOVERY.md` (safe-graphics boot, Xfce fallback, tuner disable, chroot grub repair, gleam rollback, cloud build recovery)
  - `BENCHMARKS.md` (build-side metrics measured + runtime methodology + pending results table)
- Per Rule 1 the heavy ISO/squashfs build was **NOT** run locally; it is prepared to run on GitHub Actions.

### Prompt 9 — "now github repo"
- Verified `gh` CLI authenticated as **xeroninecm-dotcom** (scopes: repo, workflow).
- Added repo-root files to `peppix-gleam/`: `.gitignore` (ignores `build/`, `iso/`, ISOs/squashfs), `README.md` (project overview + rules + cloud build instructions + layout), copied `PROJECT_STATE.md` into repo root (so agents read it from repo too).
- `git init -b main`, identity `xeroninecm-dotcom <xeroninecm-dotcom@users.noreply.github.com>`, committed **43 files** as `b351cc5` ("Initial PEPPIX + GLEAMOS source tree, cloud build workflow, docs"); verified no `build/`/`iso/` artifacts were staged.
- Created **public** GitHub repo **https://github.com/xeroninecm-dotcom/peppix-gleamos** and pushed `main` (remote `origin`).
- Push automatically triggered the cloud workflow (push path filter matched): run **52983278273** "Build PEPPIX + GLEAMOS ISO" — status **queued** at time of writing.
- `main` commit: `b351cc5`. Actions workflow id: `475750924`.

### Prompt 10 — "ok" (monitor cloud build)
- Checked run `52983278273` ("Build PEPPIX + GLEAMOS ISO"): status **in_progress** — steps 1–5 succeeded (Set up job, Checkout, Install build dependencies, Fetch GleamOS source, Download ISOs); step 6 "Mount ISOs read-only and extract root filesystems" in progress; steps 7–11 pending.
- Started a background watcher: `gh run watch 52983278273 --exit-status` logging to `/tmp/opencode/peppix-run-watch.log` (shell id `sh_2cc8b30f1001922gphY0ot0oal`). Will be notified on completion, then report result / fix failures if any.
- NOTE: pushing only `PROJECT_STATE.md` / `README.md` / `docs/**` does NOT re-trigger the workflow (path filter is `scripts/**`, `config/**`, `source/**`, `.github/workflows/build-iso.yml`).

### Prompt 11 — Cloud run 52983278273 failed → fixed layout detection
- Run `52983278273` **failed** after 1m53s at step 6 "Mount ISOs read-only and extract root filesystems": `Could not open /mnt/peppermint/live/filesystem.squashfs, because No such file or directory`.
- Root cause: the workflow's default Peppermint URL downloads the **current Nov-2026 Peppermint Debian ISO** (2,139,095,040 bytes ≈ 2.0 GiB, XLibre-based) — different from the local March-2026 ISO (1.7 GB). Probed its ISO9660 directory over HTTP Range requests (no full local download): root contains `BOOT/`, `ISOLINUX/`, `LIVE/` only; `LIVE/` contains `INITRD.IMG`, **`LIVE.SQUASHFS`** (1,949,556,736 B), `VMLINUZ`; `BOOT/GRUB/` contains `EFI.IMG` (20 MB), `GRUB.CFG`, `GRUBX64.EFI`, `THEMES`; `ISOLINUX/` has `BOOT.CAT`, `ISOLINUX.BIN`, `ISOLINUX.CFG`, c32 modules. `GRUB.CFG` entries search `/live/live.squashfs` and boot `/live/vmlinuz` + `/live/initrd.img` with `boot=live components quiet splash`; `ISOLINUX.CFG` same. No `.disk/`, no `filesystem.packages`, no `sha512sum.txt`, no `pool/dists` in this build. MBR: isohybrid (boot sig 0x55AA, GPT present, first 432 bytes non-zero — `-isohybrid-mbr` extraction still valid). Boot paths after Rock Ridge are still `isolinux/isolinux.bin`, `isolinux/boot.cat`, `boot/grub/efi.img`, so existing xorriso args remain valid.
- Fix `.github/workflows/build-iso.yml` step 6: dynamically locate the squashfs (`find /mnt/peppermint -maxdepth 4 -name '*.squashfs'`), print both ISO layouts for diagnostics, unsquashfs with `-no-progress`.
- Fix `scripts/remaster-iso.sh`: dynamically find the tree's squashfs (`find . -maxdepth 4 -name '*.squashfs'`), replace **in place keeping the original filename** (`live/live.squashfs` stays `live/live.squashfs` — grub.cfg searches that exact path); only refresh `filesystem.packages`/`filesystem.size` if present; only write `.disk/info` if `.disk/` exists; only regenerate `sha512sum.txt` if it exists.
- Committed `20b31bd` and pushed → triggered cloud run **52983966317** ("fix(build): auto-detect squashfs path") at 2026-12-31T14:42:59Z; background watcher log `/tmp/opencode/peppix-run-watch2.log`.

### Prompt 12 — Cloud build SUCCESS (run 52983966317) 🎉
- Watcher finished: run **52983966317** "Build PEPPIX + GLEAMOS ISO" — **SUCCESS in 5m29s** (job ID 164049739791). All steps green:
  - Mount/extract: Peppermint squashfs found at `/mnt/peppermint/live/live.squashfs`; GleamOS at `/mnt/gleam/live/filesystem.squashfs`.
  - **Compile: all 11 GleamOS binaries compiled from source** (cloud has `libmpv-dev` → `gleam-wallpaper-daemon` compiled from source too, 43,512 B; no prebuilt fallback needed). Binary sizes: cf-spotlight-ui 44,072; gleam-bench-ui 30,856; gleam-boot-ui 30,856; gleam-glass-ui 43,224; gleam-store-ui 47,320; gleam-update-ui 30,856; gleam-wallpaper-daemon 43,512; gleam-wallpaper-ui 47,240; gleam-webapps-ui 35,032; gleam-welcome-ui 26,760; gleamd 26,768.
  - **Overlay:** 25 Cutefish packages (same 25 as 1.2.8), 3,309 file entries, overlay = **1,994 files, 139 MB** (1 file less than local — likely local fallback libmpv not needed since daemon built from source; local fallback-libs still present).
  - **Squashfs:** built with mksquashfs zstd in 1m36s → `build/filesystem.squashfs` = **2,230,276,096 bytes** (2.1 GiB); replaced `live/live.squashfs` in place (was 1.9 GiB).
  - **ISO:** xorriso in 9.1s → `dist/peppix-gleamos-1.0-amd64.iso` = **2,420,817,920 bytes** (2.3 GiB / 1,182,040 sectors). Verification output: El Torito catalog 80; boot img 1 = BIOS `/isolinux/isolinux.bin`; boot img 2 = UEFI `/boot/grub/efi.img`; System area: `MBR isohybrid cyl-align-on GPT APM`; partition offset 16; MBR partition 1 type 0x00 start 64 size 4,728,096; partition 2 type 0xef start 324 size 40,960 (EFI); GPT ISOHybrid.
  - **Artifact:** `peppix-gleamos-1.0-amd64-iso` (artifact ID 18338490265, final size 2,420,818,766 bytes) uploaded. Download started to `/home/mvp/os-build/peppix-gleam/dist/` via `gh run download 52983966317 -n peppix-gleamos-1.0-amd64-iso -D dist` (background shell `sh_2cc933d2d0012FE3H4OjojnsQr`; slow 2.4 GB download, moved to background after 5 min).
  - `dist/SHA256SUMS.txt` + `dist/BUILD-METRICS.txt` in artifact; sha256 verification pending download completion.
  - Full run log saved at `/tmp/opencode/run-52983966317.log`.
- Deliverable 6 (bootable ISO) now **built in cloud** — pending local checksum verification + VM boot test for deliverable 8 (runtime benchmarks).

### Prompt 13 — "better readme in github and branding intro features requirement etc"
- Rewrote `README.md` (GitHub repo root, `/home/mvp/os-build/peppix-gleam/README.md`) as a full branded landing page:
  - Centered title **⚡ PEPPIX + GLEAMOS**, tagline *"Peppermint power. GleamOS glow."*, badges (Build ISO workflow status, base Peppermint/Debian 13 Trixie, desktop Cutefish Flow + Xfce fallback, target 4 GB RAM Lite Mode default, license), live build-status line (cloud run 52983966317 built, VM boot test pending).
  - Intro / What is PEPPIX + GLEAMOS + design principles.
  - Features: desktop experience table, GleamOS priority 1–10 components table with CLI, 11 compiled native binaries list, Lite Mode hardware-tier table + override rules, preserved Linux functionality.
  - Requirements: live/install (min/recommended/test target, BIOS/UEFI hybrid), cloud build, local build toolchain.
  - Build & Download: cloud workflow steps/inputs/artifact/verify, local pipeline + env overrides, link to INSTALL.
  - Architecture ASCII diagram + "why these choices" (overlay vs deb, zstd, layout auto-detect for both Peppermint layouts).
  - Current status table + short known limitations, full `gleam` CLI reference, repository layout tree, "For coding agents — READ FIRST" rules (Rule 1 no local heavy builds, etc.), docs links, credits/license/disclaimer.
- Updated `PROJECT_STATE.md`; README commit pushed to `main` (README is not in the workflow path filter, so no rebuild triggered).

### Prompt 14 — Download monitoring, then "stop downloading"
- Checked artifact download progress twice (artifact zip `/tmp/gh-artifact.422613509.zip`, total 2,420,818,766 B): 23.9% at 17m32s, 31.3% (723 MiB) at 24m38s, avg ~0.5 MiB/s → ETA ~54 min.
- User asked to stop: killed the `gh run download 52983966317` process and its wrapper (background shell `sh_2cc933d2d0012FE3H4OjojnsQr` exited 143), removed the partial `/tmp/gh-artifact.422613509.zip`, `dist/` left empty. The artifact remains available on GitHub (retention 14 days) for later download via browser or `gh run download`.

### Prompt 15 — "our next work" → cloud QEMU boot test + diagnostics (no local download)
- Decided next step: verify the ISO actually boots and collect RAM/boot data **in the cloud** (Rule 1), avoiding the slow 2.3 GiB local artifact download.
- `scripts/remaster-iso.sh`: after squashfs replacement, inject `console=tty0 console=ttyS0,115200` into `boot/grub/grub.cfg` and `isolinux/isolinux.cfg` kernel lines (serial log mirroring; harmless on real hardware), add `timeout 100` to `isolinux.cfg` if missing (Nov-2026 Peppermint isolinux.cfg has no timeout → would pause at `boot:` prompt), add GRUB serial console commands at top of grub.cfg. Verified sed logic on sample configs.
- New `scripts/cloud-boot-test.py` (pexpect + QEMU): boots ISO with `qemu-system-x86_64 -m 1536 -smp 2 -cdrom ISO -boot d -display none -serial stdio -monitor none -no-reboot -accel tcg,thread=multi`; waits up to 45 min for serial `login:`, logs in as Debian live user `user` / password `live` (confirmed from `lib/live/config/0030-user-setup` comment "Default password is: live"), runs 22 diagnostics (os-release, issue, uname, cpu, free -m, uptime, /run/gleam-tier, low-spec marker, `gleam lite status`, `gleam status`, lightdm/graphical.target active, failed units, session files, binaries list, wallpaper count, top processes, graphical procs, gleamd RSS, systemd-analyze + blame, swap/zram, command paths), writes `boot-test-logs/{serial.log,diagnostics.txt,result.json}`, exits non-zero if gating checks fail (booted_to_login, login_ok, branding PEPPIX+GLEAMOS, Debian trixie, tier=vm-fast, Lite Mode ON, cutefish session file present).
- `.github/workflows/build-iso.yml`: added `boot-test` job (`needs: build-iso`, ubuntu-24.04, timeout 70 min): checkout, download `peppix-gleamos-1.0-amd64-iso` artifact, install `qemu-system-x86 python3-pexpect`, run `cloud-boot-test.py`, always upload artifact `boot-test-logs` (14 days).
- `.gitignore`: added `boot-test-logs/`.
- Committed `81884c2`, pushed → cloud run **52989253625** started 2026-12-31T15:18:40Z (build-iso + boot-test). Background watcher log `/tmp/opencode/peppix-run-watch3.log`.
- Note for later: `gleam-hw-tune.sh` line 176 checks `/run/live/medium/live/filesystem.squashfs` to detect live medium; the Nov-2026 ISO is `live/live.squashfs`, so on a live session with ≤1.6 GB RAM it could create a `/swapfile` on the live USB. Candidate fix: also test `/run/live/medium/live/live.squashfs` or check `/run/live/medium` existence instead.

### Prompt 16 — Boot test run 52989253625: ISO booted! Login creds wrong → fixed
- Run **52989253625**: `build-iso` ✅ (6m42s, job 164067394153); `boot-test` ❌ after 4m57s (job 164070810674) — but **the ISO booted**:
  - QEMU serial log: kernel + systemd booted, `live-config.service` finished, `gleam-hw-tune.service` **started and finished OK**, LightDM starting; reached login prompt in **59.1 s** (TCG).
  - Login banner shows branding: `PEPPIX + GLEAMOS 1.0 PepOS-Live ttyS0` (from `/etc/issue`; hostname `PepOS-Live` from base).
  - Failure: `user` / `live` → `Login incorrect`. Peppermint uses its own live user: local rootfs `/etc/live/config.conf.d/10-user-setup.conf` has `LIVE_USERNAME=peplive` (hostname `PepOS-Live`); Peppermint docs: live user `peplive` / password `peplive` (or Debian live default `live`).
  - Boot-test artifacts downloaded to `~/os-build/peppix-gleam/boot-test-logs/` (diagnostics.txt, result.json, serial.log; 9.1 KB total).
- Fixed `scripts/cloud-boot-test.py`: login now loops over candidates `[(peplive,live),(peplive,peplive),(peplive,""),(user,live),(user,user)]`, handles "Login incorrect" + re-prompt, records `login_credentials`, raises if none work.
- Committed `7cbab99`, pushed → cloud run **52991245857** started 2026-12-31T15:31:58Z; watcher log `/tmp/opencode/peppix-run-watch4.log`.

### Prompt 17 — "one new rule only build iso after asking me. and in this os no password required. no lock. sudo and root by default. no lockscreen."
- **Rule change:** workflow `.github/workflows/build-iso.yml` is now **manual-only** (`workflow_dispatch` only; the `push` trigger was removed). Canceled the auto-triggered run `52991245857` (user request). Pushed commits no longer build anything; builds only happen after explicit user approval. Updated README agent rules + INSTALL.md + this file.
- **No-password / no-lock / root-default implementation:**
  - New config files:
    - `config/security/99-peppix-gleam.sudoers` → `/etc/sudoers.d/99-peppix-gleam` (mode 0440): `Defaults !authenticate`, `NOPASSWD` for `root`, `%sudo`, `%wheel`, `%users`, `peplive`, `user`.
    - `config/security/49-peppix-gleam-nopasswd.rules` → `/etc/polkit-1/rules.d/49-peppix-gleam-nopasswd.rules`: polkit always returns `YES` for root/sudo/wheel/users (no password dialogs).
    - `config/lightdm/50-peppix-gleam.conf` → `/etc/lightdm/lightdm.conf.d/50-peppix-gleam.conf`: `autologin-user=peplive`, `autologin-user-timeout=0`, `autologin-session=cutefish-wayland`, `user-session=cutefish-wayland`.
    - `config/lock/light-locker.desktop` → `/etc/xdg/autostart/light-locker.desktop` (`Hidden=true`).
    - `config/lock/{light-locker,light-locker-command,xflock4}` → no-op scripts overwriting `/usr/bin/*` (locking does nothing).
    - `config/lock/xfce4-power-manager.xml` → `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml` (`lock-screen=false`).
    - `config/live-config/0045-peppix-gleam` → `/usr/lib/live/config/0045-peppix-gleam` (executable): live boot hook after `0030-user-setup` + `0040-sudo`; clears passwords for `root` + live user via `usermod -p ''` (`passwd -d` fallback), sets root shell `/bin/bash`, adds live user to `sudo,users,autologin`, ensures `@includedir /etc/sudoers.d` in `/etc/sudoers`, writes LightDM autologin drop-in with detected live user, removes locker autostarts / neutralizes binaries, writes Xfce power-manager no-lock XML, touches `/var/lib/live/config/peppix-gleam`.
    - `config/systemd/gleam-firstboot.sh` + `config/systemd/gleam-firstboot.service` (enabled in `multi-user.target.wants`, conditions skip live) → installed-system first boot: clears root + first UID≥1000 user passwords, enables root, adds user to sudo/users/autologin, writes LightDM autologin drop-in for that user, disables lockers, marker `/var/lib/gleam/firstboot-done`.
  - `scripts/prepare-overlay.sh`: new step `[4b/7]` installs all of the above into the overlay.
  - `scripts/gleam-cli`: new `gleam session [cutefish|xfce|status]` command → writes `/etc/lightdm/lightdm.conf.d/60-peppix-gleam-session.conf` (overrides session) and restarts LightDM so Xfce fallback is reachable despite autologin.
  - `scripts/cloud-boot-test.py`: empty-password login candidates now come first (`peplive/""`, `user/""`, `root/""`, legacy passwords last), added checks for password status, root shadow EMPTY, `sudo -n` NOPASSWD, sudoers file, PAM `nullok`, effective LightDM autologin/session config, lock-screen neutralization + no running lockers, live component marker; new gating checks `login_empty_password`, `sudo_nopasswd_ok`, `root_password_empty`, `pam_nullok`, `autologin_configured`, `lockscreen_disabled`.
  - `config/systemd/gleam-hw-tune.sh`: live-medium guard fixed to `! -d /run/live/medium` (works for both `live/live.squashfs` and old `filesystem.squashfs` layouts; prevents creating a swapfile on the live USB).
  - Shared helper `config/session/gleam-session-config` → `/usr/libexec/cutefish-compat/gleam-session-config` (used by `0045-peppix-gleam`, `gleam-firstboot.sh`, `gleam session`): rewrites `/etc/lightdm/lightdm.conf` `[Seat:*]` with `autologin-user`, `autologin-user-timeout=0`, `autologin-session`, `user-session` and writes the same to `/etc/lightdm/lightdm.conf.d/50-peppix-gleam.conf` (so values override base `lightdm.conf` regardless of drop-in load order). Tested locally against a copy of the base `lightdm.conf` (cutefish → xfce switch and no-`[Seat:*]` fallback).
  - Docs updated: README.md (status, no-password/no-lock/root-default features, manual-only builds, agent rules), docs/INSTALL.md (build/build approval, session switching, no-password defaults), docs/KNOWN-ISSUES.md (issues 1, 7, 14, new 15 security note), docs/BENCHMARKS.md (cloud build metrics + 59.1 s QEMU boot measurement).
  - Validation: `bash -n` / `sh -n` clean on all touched scripts; `python3 -m py_compile scripts/cloud-boot-test.py` clean; XML parses; workflow triggers confirmed = `workflow_dispatch` only (`grep`); local `prepare-overlay.sh` re-run OK → overlay 2,007 files · 142 MB with all new files at expected paths/modes (sudoers 0440, helper 0755, firstboot symlink in `multi-user.target.wants`). Note: `visudo` and PyYAML not installed on host, so sudoers syntax was reviewed manually and YAML checked by grep.
  - Committed `669ec8b` and pushed to `main`; `gh run list --limit 3` right after the push showed no new run (latest remains canceled `52991245857`) → manual-only workflow confirmed working.
  - **No ISO build was started** after these changes (per new rule; waits for user's go-ahead).

### Prompt 18 — "now i want to reduce size of iso minimum 2gb and fully high performance opeprating system no glass style"
- **Goal:** shrink the ISO below 2 GB, make the OS fully high-performance by default, and remove the Liquid Glass style by default.
- **ISO size reduction:**
  - New `scripts/slim-rootfs.sh` (run by `remaster-iso.sh` as step `[2b/6]` on the extracted rootfs before mksquashfs):
    - Deduplicates Peppermint's 7 `Tela-circle*` icon variants (keep `Tela-circle`, replace other 6 variant dirs with symlinks → all theme names still resolve).
    - Removes `/usr/share/{doc,man,info,help,gtk-doc,lintian}` contents.
    - Removes non-English translations (`/usr/share/locale` keeps `en*`, `C`, `POSIX`; `locale.alias` kept).
    - Cleans APT lists/caches (`/var/lib/apt/lists/*`, `/var/cache/apt/*.bin`, archives), debconf old files, `/var/cache/man`, `/var/log`, `/tmp`, `/var/tmp`.
    - Removes non-x86 firmware `/usr/lib/firmware/qcom` (Qualcomm ARM SoC firmware) and `/usr/lib/firmware/netronome` (Netronome SmartNICs); all x86 GPU/Wi-Fi/Ethernet/Bluetooth/audio firmware kept.
    - Removes `/usr/share/pocketsphinx` (unused speech model).
  - `scripts/remaster-iso.sh`: squashfs defaults now **zstd level 19, 1 MiB blocks** (`SQUASH_LEVEL=19`, `SQUASH_BLOCK=1M`); handles xz fallback without zstd-only flag. Build time increases (~15–25 min).
  - `.github/workflows/build-iso.yml`: BUILD-METRICS adds `squashfs_compressor=zstd-19-block-1M`, `iso_gib`, `iso_under_2gb`.
- **High performance + no glass style:**
  - `config/cutefish/services.conf`: `[Appearance] ReduceTransparency=true`, `ContinuousCorners=false` (no blur/transparency, square corners).
  - New `config/cutefish/shell.conf` → `/etc/skel/.config/cutefish/shell.conf`: flat non-floating dock `Style=1`, `IconSize=48`, `MagnifiedIconSize=48` (no magnification), `MinimizeEffect=0` (no genie animation), `EdgeMargins=8`.
  - `config/cutefish/gtk-3.0-settings.ini`: `gtk-enable-animations=false`.
  - New `config/performance/xfwm4.xml` → `/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml`: Xfce compositing OFF (`use_compositing=false`, box move/resize preview off).
  - `scripts/prepare-overlay.sh`: installs `shell.conf` and `xfwm4.xml` into the overlay (overlay now 2,009 files · 142 MB locally).
  - `config/systemd/gleam-hw-tune.sh`:
    - CPU governor: `performance` when AC/desktop (no battery or AC online), `schedutil`/`ondemand` on battery.
    - **Lite Mode ON for EVERY tier by default** (`LOW_SPEC=1` unless `/etc/gleam/lite-mode.conf` has `LITE_MODE=off`).
    - Writes every user's `~/.config/cutefish/services.conf` with `ReduceTransparency=true` + `ContinuousCorners=false` (unless `~/.config/gleam/manual-glass`), forces `gtk-enable-animations=false` in existing GTK settings, creates flat `shell.conf` if missing. Final log line now `PerfMode=high Glass=off`.
  - `scripts/gleam-cli`:
    - `gleam lite on|off|toggle|status` now uses sudo (passwordless) to touch/remove `/run/gleam-low-spec`, persists choice in `/etc/gleam/lite-mode.conf` (`LITE_MODE=on|off`), and live-applies via gdbus (`setReduceTransparency`, `setContinuousCorners`) when in a session.
    - `gleam status` shows Lite Mode + CPU governor; help text updated.
  - `scripts/cloud-boot-test.py`: new checks `glass_config`, `skel_defaults`, `xfce_compositor`, `cpu_governor`; new gating checks `glass_style_disabled` (services.conf ReduceTransparency=true + ContinuousCorners=false + shell.conf Style=1/MagnifiedIconSize=48 + gtk animations false) and `xfce_compositing_off`; new informational `iso_under_2gb`.
  - Docs updated: README.md (features, requirements/targets, Lite Mode section, build steps, status, commands, layout, agent rules), docs/INSTALL.md (no-glass/high-perf + slimming), docs/KNOWN-ISSUES.md (issues 4, 16, 17), docs/BENCHMARKS.md (Prompt 18 targets).
- Validation: syntax checks (`bash -n`, `sh -n`, `py_compile`, XML parse) pass; `slim-rootfs.sh` tested on a synthetic rootfs tree (Tela symlinks, locale keep/remove, doc/man/apt clean, qcom/netronome removed, i915 kept, pocketsphinx removed); local `prepare-overlay.sh` re-run OK (2,009 files · 142 MB) with new skel/xfwm4 files verified.
- Committed `79d73c6` and pushed to `main`; `gh run list` right after the push showed no new run (latest remains canceled `52991245857`) → manual-only workflow respected.
  - **No ISO build was started** (Rule 2; waits for user's approval).

### Prompt 19 — "optimize for minimal ram consumption 400-500 mb on idle max"
- **System services masked** (`scripts/prepare-overlay.sh` step `[4c/7]`, `/etc/systemd/system/<unit>` → `/dev/null`): `avahi-daemon.service`, `avahi-daemon.socket`, `cups-browsed.service`, `ModemManager.service`, `cron.service`, `smartmontools.service`, `lm-sensors.service`, `apt-daily.timer`, `apt-daily-upgrade.timer`, `man-db.timer`. All reversible via `systemctl unmask`.
- **Per-user units masked** (`prepare-overlay.sh` step `[6b/7]`, `/etc/systemd/user/<unit>` → `/dev/null`): `filter-chain.service`, `mpris-proxy.service`, `gnome-keyring-daemon.{service,socket}`, `gcr-ssh-agent.{service,socket}`.
- **Printing kept working via socket activation** (`scripts/slim-rootfs.sh` 4c): removes `cups.service`/`cups.path` from `*.wants`; `cups.socket` stays enabled and starts CUPS on demand.
- **Xfce/X11/GNOME autostart excluded from Cutefish** (`slim-rootfs.sh` 4b): appends `NotShowIn=Cutefish;` to existing entries among `nm-applet`, `print-applet`, `pulseaudio`, `xfce4-clipman-plugin-autostart`, `xfce4-notifyd`, `xfce4-power-manager`, `xfsettingsd`, `xiccd`, `polkit-mate-authentication-agent-1`, `org.gnome.SettingsDaemon.DiskUtilityNotify`, `xdg-user-dirs-kde`, `xfce4-screensaver`; they still run in the Xfce session (`XDG_CURRENT_DESKTOP=XFCE`).
- **GleamOS/Cutefish autostart trimmed:** `config/autostart/gleam-welcome.desktop` now `Hidden=true` + `X-GNOME-Autostart-enabled=false` (launch via `gleam welcome`); `gleam-wallpaper-sync.desktop` now one-shot `Exec=/usr/bin/gleam-wallpaper apply` (replaces persistent `sync-daemon`); `cutefish-calendar-reminders`, `cutefish-clock-alarms`, `cutefish-installer` hidden in `prepare-overlay.sh` step `[6b/7]` after GleamOS copies (also re-installs welcome/wallpaper/auto-visual overrides there so they win). `gleam-auto-visual.desktop` stays hidden.
- **ZRAM fixed + enabled** (`config/systemd/gleam-hw-tune.sh`): `MEM_KB` now computed at top (fixes `set -u` abort when zram section referenced it early); `modprobe zram` fallback; selects `zstd` if available; `/dev/zram0` = half RAM capped 2 GiB, `swapon -p 100`; guarded.
- **Fixed modules-load bug**: new `config/systemd/cutefish-compat-modules.conf` → `/etc/modules-load.d/cutefish-compat.conf` (`fuse`, `zram`), replacing GleamOS's malformed un-commented `binder_linux is loaded on-demand…` line that failed `systemd-modules-load.service`.
- **`gleam lite` user-config polish** (`scripts/gleam-cli`): `_persist_lite` now rewrites user `cutefish/services.conf` + `shell.conf` (flat/no-glass on, glass/dock options off), writes `~/.config/gleam/manual-glass` marker, toggles gsettings animations.
- **`gleam-hw-tune.sh` GTK/shell defaults hardened**: creates missing dirs/settings; forces `gtk-enable-animations=false` even if key absent; enforces flat dock (`Style=1`, `MagnifiedIconSize=48`, `MinimizeEffect=0`) in existing `shell.conf` too.
- **Boot test gates added** (`scripts/cloud-boot-test.py`): new checks `desktop_ready` (wait up to 180 s for `cutefish-compositor`, +15 s settle, uptime + graphical procs), `idle_ram` (+20 s; `/proc/meminfo` `idle_total_mb`/`idle_used_mb`/`idle_available_mb`, `free -m`, top RSS, `swapon`/`zramctl`), `light_services` (7 units), `autostart_filter`, `autostart_procs`, `idle_daemons`; new gates `desktop_compositor_running`, `idle_ram_under_500mb` (`idle_used_mb ≤ 500`), `light_services_masked` (avahi-daemon, cups-browsed, ModemManager, cron, smartmontools, lm-sensors, cups.service = inactive), `base_autostart_excluded`, `no_base_autostart_procs`, `idle_daemons_stopped`.
- **Docs updated:** `README.md` (minimal-RAM feature/section, target badge, workflow description, checklist, layout, agent rules), `docs/INSTALL.md` (minimal-RAM section), `docs/KNOWN-ISSUES.md` (#18 full trade-off/re-enable list), `docs/BENCHMARKS.md` (Prompt 19 idle-RAM methodology + gate + targets), this file.
- Validation: `bash -n` on scripts, `py_compile` on boot test, XML parse OK; synthetic `slim-rootfs.sh` test (autostart `NotShowIn` add/append, CUPS wants removed, cups.socket kept, firmware/docs handling); local `prepare-overlay.sh` re-run OK (masks, modules-load, user masks, hidden/one-shot autostart verified).
- **No ISO build was started** (Rule 2; waits for user's approval). Actual idle RAM still to be measured in the next approved cloud boot test.

---

## 3. CURRENT STATE (AS OF LAST UPDATE)

**Workspace layout (`/home/mvp/os-build/`):**
```
os-build/
├── research/
│   ├── gleam-os-repo/                 # cloned GleamOS GitHub repo
│   ├── 1-SOURCE-INSPECTION-REPORT.md
│   ├── 2-COMPONENT-COMPARISON.md
│   └── 3-DEPENDENCY-COMPATIBILITY-REPORT.md
├── gleam-root/                        # extracted GleamOS 1.2.8 squashfs (5.1 GB)
├── peppermint-root/                   # extracted Peppermint squashfs (~2.7 GB)
└── peppix-gleam/                      # custom distribution source tree
    ├── packages/base-packages.list
    ├── config/{systemd,security,lightdm,lock,live-config,performance,session,grub,cutefish,desktop,autostart,apt,xfce,plymouth}
    ├── scripts/{build-binaries.sh, prepare-overlay.sh, slim-rootfs.sh, remaster-iso.sh, build-all.sh, cloud-boot-test.py, gleam-cli}
    ├── source/{*.c, Makefile, LICENSE, protocols/*.xml}
    ├── build/{bin/, fallback-libs/, overlay/, proto-gen/, ...}
    ├── iso/                           # target for final ISO (not built yet)
    ├── docs/{INSTALL,KNOWN-ISSUES,RECOVERY,BENCHMARKS}.md
    └── overlays/                      # empty scaffolding
```

**Mounted (read-only) at:** `/mnt/gleam` (GleamOS ISO), `/mnt/peppermint` (Peppermint ISO).
**Pendrive:** `/media/mvp/Ventoy` (29 GB exFAT, Ventoy) — untouched.
**SparkyLinux host OS:** untouched.

**GitHub repository:** https://github.com/xeroninecm-dotcom/peppix-gleamos (PUBLIC, branch `main`, initial commit `b351cc5`; Prompt 17 `669ec8b` + docs `84829b8`; Prompt 18 `79d73c6` + docs `f613723`; Prompt 19 `037135a`)
**Workflow trigger:** **MANUAL-ONLY** (`workflow_dispatch`) since Prompt 17 — pushing commits does NOT trigger a build. **Rule 2: ask the user before starting any ISO build.**
**Cloud build runs:**
- `52983278273` — FAILED (1m53s): step 6 `live/filesystem.squashfs` not found; cause = cloud downloads Nov-2026 Peppermint ISO with new `live/live.squashfs` layout. Fixed in `20b31bd`.
- `52983966317` — ✅ **SUCCESS** (5m29s, 2026-12-31T14:42:59Z→14:48:27Z): built bootable 2.3 GiB hybrid ISO + artifact `peppix-gleamos-1.0-amd64-iso` (artifact ID 18338490265). Log saved at `/tmp/opencode/run-52983966317.log`.
- `52989253625` — ⚠️ build-iso ✅ (6m42s) but boot-test ❌ (4m57s): ISO booted to login in 59.1 s (PEPPIX+GLEAMOS branding shown, gleam-hw-tune ran OK, LightDM starting) but `user`/`live` login rejected → Peppermint live creds are `peplive` (fixed in `7cbab99`).
- `52991245857` — ❌ **CANCELED** by user request (was auto-triggered by push of `7cbab99`, stopped at ~3m21s during binary compile after the user announced the "ask before build" rule).

**Local artifact:** download stopped by user at ~33%; `dist/` empty. Artifacts from old runs remain on GitHub for 14 days but pre-date the no-password/manual-build changes. Re-download later via browser or `gh run download <run-id> -n peppix-gleamos-1.0-amd64-iso -D dist`.

**Build status:**
- ✅ `build-binaries.sh` — succeeded locally (11 binaries; 10 compiled + 1 prebuilt fallback locally) and in cloud (all 11 compiled from source incl. `gleam-wallpaper-daemon` with `libmpv-dev`).
- ✅ `prepare-overlay.sh` — succeeded locally (1,995 files, 142 MB; 2,007 files after Prompt 17; 2,009 files · 142 MB after Prompt 18; re-run OK after Prompt 19 with service/user masks, modules-load fix and autostart overrides verified) and in cloud (1,994 files, 139 MB for the old run).
- ✅ `slim-rootfs.sh` (Prompt 18 + 19) — tested on a synthetic rootfs (Tela dedupe symlinks, locale keep/remove, docs/man/apt clean, qcom+netronome removed, i915 kept, pocketsphinx removed; Prompt 19: `NotShowIn=Cutefish;` added/appended to base autostart entries, `cups.service`/`cups.path` wants removed, `cups.socket` kept); not yet run in cloud. Expected squashfs ~1.5–1.8 GB → ISO target **< 2 GB**. Prompt 19 idle-RAM gate `idle_ram_under_500mb` not yet measured in cloud.
- ✅ `remaster-iso.sh` — succeeded in GitHub Actions run 52983966317: squashfs 2,230,276,096 B (zstd), ISO 2,420,817,920 B, BIOS+UEFI El Torito, MBR isohybrid+GPT+APM verified.
- 🟡 ISO artifact — no local ISO (download canceled); latest built ISO artifacts (runs 52983966317 / 52989253625) pre-date the new no-password/no-lock policy. Next build (only after user approval) will include them and the full cloud boot test.
- Docs present: `docs/INSTALL.md`, `docs/KNOWN-ISSUES.md`, `docs/RECOVERY.md`, `docs/BENCHMARKS.md`.

**Two Peppermint layouts (important):**
- Local ISO (March 2026, used for research/extraction): `live/filesystem.squashfs`, `.disk/info`, `sha512sum.txt`, `pool/`, `dists/`; 1.7 GB.
- Cloud default URL now serves Nov-2026 ISO (XLibre): 2,139,095,040 B; root `BOOT/`, `ISOLINUX/`, `LIVE/`; squashfs at **`live/live.squashfs`** (1,949,556,736 B); `boot/grub/efi.img` (20 MB); `grub.cfg` searches `/live/live.squashfs`; no `.disk/`, no `filesystem.packages`, no `sha512sum.txt`. Boot paths (`isolinux/isolinux.bin`, `isolinux/boot.cat`, `boot/grub/efi.img`) unchanged → xorriso flags unchanged. Both layouts handled dynamically by the scripts now.

**Cross-distro compatibility facts learned:**
- Peppermint ISO: Debian 13.8 (`13.8+deb13u3`), kernel 6.12.73+deb13-amd64, Xfce4/X11/LightDM/Plank, squashfs xz 128K.
- GleamOS ISO: Debian 13.8 (`13.8+deb13u8`), glibc 2.41 (same), Cutefish Flow/Wayland, squashfs zstd 16/1M, 25 Cutefish packages installed.
- Cutefish package files can be copied by dpkg `.list` (kernel/glibc/Qt6 base compatible). Cutefish packages are integrated as an overlay (not registered in dpkg status — documented as known limitation; apt won't manage them directly).
- Host build tools present: gcc 14.2, make, pkg-config, wayland-scanner, unsquashfs, mksquashfs 4.6.1, xorriso 1.5.6; dev libs: gtk+-3.0, gio-2.0, wayland-client, wayland-egl, egl, glesv2, cairo; **missing:** libmpv dev, cubic, live-build, debootstrap, isolinux tools (`isohdpfx.bin` extracted from original ISO instead).
- Original Peppermint ISO boot layout: El Torito BIOS `/isolinux/isolinux.bin`, UEFI `/boot/grub/efi.img`; isohybrid MBR+GPT+APM; MBR code extracted as `build/isohdpfx.bin` at remaster time.

---

## 4. DELIVERABLES CHECKLIST

| # | Deliverable | Status |
|---|-------------|--------|
| 1 | Source inspection report | ✅ Done (`research/1-SOURCE-INSPECTION-REPORT.md`) |
| 2 | Peppermint vs GleamOS component comparison | ✅ Done (`research/2-COMPONENT-COMPARISON.md`) |
| 3 | Dependency and compatibility report | ✅ Done (`research/3-DEPENDENCY-COMPATIBILITY-REPORT.md`) |
| 4 | Custom distribution source tree | ✅ Created (`peppix-gleam/`) — mostly complete |
| 5 | Reproducible build scripts | ✅ Written (`build-binaries.sh`, `prepare-overlay.sh`, `remaster-iso.sh`, `build-all.sh`) + ✅ cloud workflow `.github/workflows/build-iso.yml` |
| 6 | Custom bootable ISO | ✅ Built in cloud (run 52983966317, 2.3 GiB, BIOS+UEFI verified structurally) — artifact `peppix-gleamos-1.0-amd64-iso`; runtime boot test pending |
| 7 | Installation instructions | ✅ Written (`docs/INSTALL.md`) |
| 8 | RAM and boot benchmarks | 🟡 Build-side metrics measured locally; runtime benchmarks pending booted ISO (`docs/BENCHMARKS.md` has methodology + placeholder table) |
| 9 | Known issues and recovery instructions | ✅ Written (`docs/KNOWN-ISSUES.md`, `docs/RECOVERY.md`) |

**Note on Rules 1 & 2 vs deliverables:** big builds must run in GitHub Actions (Rule 1) and **only after the user asks** (Rule 2; workflow is manual-only). Deliverable 6's ISO has been produced in cloud (run 52983966317) and boot-started in QEMU (run 52989253625, 59.1 s to login); the next approved build will validate the passwordless/no-lock/root-default changes and the updated boot test. Local work has been limited to lightweight single-file compiles, overlay file copies, config edits and syntax checks.

---

## 5. KNOWN ISSUES / NOTES SO FAR

- ✅ Overlay bug fixed: `prepare-overlay.sh` originally copied directory entries from dpkg `.list` recursively (pulled GBs of `/usr/lib`); now skips directories and copies only files/symlinks. Overlay complete: 1,995 files, 142 MB.
- `gleam-wallpaper-daemon` compiled from source needs `libmpv-dev` (not installed on host); currently falls back to GleamOS 1.2.8 prebuilt daemon + bundled `libmpv.so.2` runtime. On the cloud builder with `libmpv-dev` installed, `build-binaries.sh` compiles it from source automatically.
- The workflow repo root must be the `peppix-gleam/` tree (contains `scripts/`, `config/`, `source/`, `docs/`, `.github/`). Workflow env passes `GLEAM_ROOT`, `REPO`, `PEPPERMINT_ISO`, `PEPPERMINT_ROOT`, `ISO_MOUNT`, `OUT_ISO` to scripts; scripts support these overrides.
- Workflow defaults: Peppermint `peppermint_debian-amd64.iso` via SourceForge URL; GleamOS v1.3.0 ISO from GitHub releases. Override via workflow_dispatch inputs if URLs change (pin v1.2.8 if 1.3.0 Cutefish packages cause issues).
- Cutefish packages are copied as files (not dpkg-registered) to avoid unresolved virtual ABI deps (`qt6-base-private-abi`, `qt6-declarative-private-abi`).
- Peppermint's original `live/filesystem.squashfs` uses xz; remaster script uses zstd (initrd includes libzstd; Debian kernel supports squashfs zstd). If boot issues arise, switch `SQUASH_COMP=xz` (slower).
- Remaster script extracts 432-byte isohybrid MBR code from original Peppermint ISO for bootable USB boot.
- `config/desktop/*.desktop` files were created for session listing but actual session startup may need verification; GleamOS's real session file is `cutefish-wayland.desktop` (copied from GleamOS root by overlay script).
- `packages/base-packages.list` includes `gparted` twice and some package names may not exist exactly in Debian Trixie repos (e.g. `socket-activated-printing`, `polkit-kde-agent-1`) — needs validation before any apt-based rebuild.
- No Ice app found inside Peppermint's extracted rootfs; treat as optional/post-install; GleamOS `gleam-webapps-ui` is the primary web-app solution.
- `~/os-build/peppix-gleam/config/apt` and `overlays/` directories are placeholders (empty scaffolding).
- **Prompt 17 policy (no password · no lock · sudo/root by default):** implemented via static overlay files (sudoers.d, polkit rule, LightDM autologin drop-in, locker no-op stubs, hidden light-locker autostart, Xfce power-manager XML) + live-config component `0045-peppix-gleam` + installed-system `gleam-firstboot.service`. Not yet verified in a VM because no build is allowed without user approval. Assumption: PAM `common-auth` has `pam_unix.so nullok` (confirmed in local Peppermint rootfs); boot test now gates on `pam_nullok`. The installer's own password screen is not removed; first-boot service clears the installed user's/root's passwords and enables autologin.
- **Local rootfs oddity:** several files in `~/os-build/peppermint-root` (e.g. `/usr/bin/live-config`, `/etc/sudoers`, Xfce XML defaults, locker binaries) are 0 bytes / appear truncated from the earlier local extraction, so static assumptions should be checked against the cloud-fresh rootfs; overlay/scripts do not depend on local file content.
- `gleam-hw-tune.sh` live-medium check fixed to `! -d /run/live/medium` (Prompt 17).
- `gleam session xfce|cutefish` added so the Xfce fallback remains reachable despite autologin (writes `/etc/lightdm/lightdm.conf.d/60-peppix-gleam-session.conf` and restarts LightDM).
- **Prompt 19 policy (minimal idle RAM 400–500 MB, max 500 MB):** masked system units (avahi-daemon/socket, cups-browsed, ModemManager, cron, smartmontools, lm-sensors, apt-daily + apt-daily-upgrade + man-db timers), masked user units (filter-chain, mpris-proxy, gnome-keyring-daemon, gcr-ssh-agent), CUPS socket-activated, Xfce/X11 autostart excluded from Cutefish via `NotShowIn=Cutefish;`, welcome/installer/reminder/alarm autostart hidden, wallpaper restore one-shot, fixed modules-load (`fuse`+`zram`), ZRAM zstd half-RAM (max 2 GiB, prio 100). Trade-offs/re-enable commands in `docs/KNOWN-ISSUES.md` #18. Boot test waits for Cutefish compositor and gates `idle_ram_under_500mb` + daemon/autostart checks. Actual idle RAM not yet measured (next approved build).
- **Prompt 18 policy (ISO < 2 GB · high performance · no glass):** `slim-rootfs.sh` strips duplicate Tela-circle icon variants (symlink), non-English locales, docs/man/help, APT lists/caches, non-x86 `qcom`/`netronome` firmware and pocketsphinx model; zstd-19 + 1M blocks. No-glass/high-perf defaults are static overlay configs (`config/cutefish/{services.conf,shell.conf,gtk-3.0-settings.ini}`, `config/performance/xfwm4.xml`) + `gleam-hw-tune.sh` (Lite Mode ON every tier, performance governor on AC/desktop) + `gleam lite` persistence (`/etc/gleam/lite-mode.conf`). Not yet verified in a VM (no build without approval). Trade-offs documented in `docs/KNOWN-ISSUES.md` #16–17; English-only UI after slimming.

---

## 6. NEXT STEPS (SUGGESTED ORDER)

1. **Ask the user whether to start a new ISO build** (Rule 2). Only after explicit approval: `gh workflow run build-iso.yml` (workflow is manual-only; do NOT push to trigger). Watch the run (~15–25 min due to zstd-19); fix any failures locally with lightweight checks and push (pushes do not rebuild).
2. After the approved build + boot test pass: check `BUILD-METRICS.txt` (`iso_bytes`, `iso_under_2gb`; target < 2 GB) and download `boot-test-logs`; verify gating checks: empty-password live login, `sudo -n` OK, root shadow EMPTY, PAM nullok, LightDM autologin → `cutefish-wayland`, lockers removed/no-op and none running, tier `vm-fast`, Lite Mode ON, `glass_style_disabled`, `xfce_compositing_off`, `desktop_compositor_running`, `idle_ram_under_500mb` (review `idle_used_mb`, `free -m`, top RSS, `zramctl`), `light_services_masked`, `base_autostart_excluded`, `no_base_autostart_procs`, `idle_daemons_stopped`; check `iso_under_2gb` and `cpu_governor`. Fill `docs/BENCHMARKS.md` results table from `boot-test-logs`. If idle RAM > 500 MB, inspect top-RSS entries and mask/trim the largest non-essential consumer (without breaking desktop/audio/networking). If ISO is still > 2 GB, consider next slimming step (e.g. remove additional non-x86 firmware dirs, strip unused icon themes) or `SQUASH_COMP=xz`.
3. Optionally test Xfce fallback with `gleam session xfce` in the VM / on hardware.
4. Copy tested ISO to Ventoy pendrive (`/media/mvp/Ventoy`) only after user approval; test live boot on hardware.
5. Validate `base-packages.list` against Debian Trixie repos (fix duplicates/placeholder names).
6. Optionally register Cutefish packages properly in dpkg or package them as .debs for clean APT management.
7. After every future prompt/task: **append a new entry under "Work Done" in this file and update sections 3–6 accordingly.**

---

## 7. QUICK REFERENCE — KEY COMMANDS

```bash
# Inspect project tree
find ~/os-build/peppix-gleam -maxdepth 3 | sort

# Re-run research docs (already exist)
ls ~/os-build/research/*.md

# Build binaries (lightweight; already succeeded)
bash ~/os-build/peppix-gleam/scripts/build-binaries.sh

# Assemble overlay (lightweight file copy, validates new config installs locally)
bash ~/os-build/peppix-gleam/scripts/prepare-overlay.sh

# Test rootfs slimming (lightweight, safe on a temp dir copy only)
bash ~/os-build/peppix-gleam/scripts/slim-rootfs.sh /tmp/opencode/test-rootfs

# Minimal-RAM diagnostics / reversals
zramctl; swapon --show; free -m
systemctl is-active avahi-daemon cups-browsed ModemManager cron smartmontools lm-sensors cups.service
systemctl unmask avahi-daemon.service avahi-daemon.socket   # restore mDNS/.local discovery
systemctl enable --now cups.service                          # if socket-activated printing misbehaves

# Trigger cloud build — ONLY AFTER ASKING THE USER (Rule 2; manual-only workflow)
# gh workflow run build-iso.yml

# Full remaster (HEAVY — per Rule 1, should run in GitHub Actions, not locally)
bash ~/os-build/peppix-gleam/scripts/remaster-iso.sh

# Deliverable output path
~/os-build/peppix-gleam/iso/peppix-gleamos-1.0-amd64.iso
```

---

*This file is the canonical project state document. Coding agents: read first, follow section 0 rules, update after every task.*
