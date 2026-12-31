# PEPPIX + GLEAMOS — PROJECT STATE & AGENT HANDBOOK

> **READ THIS FILE FIRST.** Every coding agent working on this project must read this file before doing anything, follow the rules below, and update the "Work Done" section after every prompt/task.

**Last updated:** 2026-12-31 (initial full history written)

---

## 0. RULES FOR ALL CODING AGENTS (READ FIRST)

1. **NO LOCAL HEAVY BUILDS — EVER.** Do **not** build anything locally on this machine beyond lightweight / trivial checks that are possible on the device (small compiles of single files, config edits, reading/mounting files, quick tests). Any big build (ISO build, full package builds, heavy compiles, full squashfs compression, large downloads) must be done in **GitHub Actions cloud workflows** — not on this PC. If a build is needed, write/prepare the workflow or scripts so the user can run it on GitHub Actions.
2. **Never modify the user's existing SparkyLinux installation** and **never format, partition, or repartition any disk/drive.**
3. **Mount ISOs read-only** (`-o loop,ro`) and never write to `/media/mvp/Ventoy` unless the user explicitly asks (e.g. to copy the final ISO).
4. **All project work lives under `/home/mvp/os-build/`** (source tree, extracted roots, build outputs, research docs). Do not scatter files elsewhere.
5. **Update this file (`/home/mvp/Desktop/PROJECT_STATE.md`) after every prompt/work item is done:** append what was done, files created/changed, current state, and next steps.
6. Preserve normal Linux functionality when building: APT, networking, audio, hardware support, application compatibility.
7. **Lite Mode must be the default on low-end hardware (≤ 4 GB RAM)** — disable live wallpapers, heavy transparency, and optional compatibility layers until requested.
8. Do not copy the complete GleamOS root filesystem into the Peppermint base — selectively integrate compatible components and build Debian packages where possible.
9. Keep deliverables in sync with the checklist in section 7.

---

## 1. PROJECT OVERVIEW

**Goal:** Build a custom Linux distribution **"PEPPIX + GLEAMOS"**:
- **Foundation:** Peppermint OS (Debian-based, Xfce desktop) — from local ISO.
- **Selectively integrate** GleamOS components from the real GitHub project: **https://github.com/Spidermonkey1234/gleam-os** (NOT LimeOS).
- **Target hardware:** user's PC with **4 GB RAM** class (actual build machine: Intel Celeron N3060, 3.7 GB RAM).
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
  10. Gleam hardware-adaptive Lite Mode (default ON for ≤ 4 GB RAM)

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
    ├── config/{systemd,grub,cutefish,desktop,autostart,apt,xfce,plymouth}
    ├── scripts/{build-binaries.sh, prepare-overlay.sh, remaster-iso.sh, build-all.sh, gleam-cli}
    ├── source/{*.c, Makefile, LICENSE, protocols/*.xml}
    ├── build/{bin/, fallback-libs/, overlay/, proto-gen/, ...}
    ├── iso/                           # target for final ISO (not built yet)
    ├── docs/                          # empty — remaining docs to write
    └── overlays/                      # empty scaffolding
```

**Mounted (read-only) at:** `/mnt/gleam` (GleamOS ISO), `/mnt/peppermint` (Peppermint ISO).
**Pendrive:** `/media/mvp/Ventoy` (29 GB exFAT, Ventoy) — untouched.
**SparkyLinux host OS:** untouched.

**GitHub repository:** https://github.com/xeroninecm-dotcom/peppix-gleamos (PUBLIC, branch `main`, initial commit `b351cc5`, latest `20b31bd`)
**Cloud build runs:**
- `52983278273` — FAILED (1m53s): step 6 `live/filesystem.squashfs` not found; cause = cloud downloads Nov-2026 Peppermint ISO with new `live/live.squashfs` layout. Fixed in `20b31bd`.
- `52983966317` — ✅ **SUCCESS** (5m29s, 2026-12-31T14:42:59Z→14:48:27Z): built bootable 2.3 GiB hybrid ISO + artifact `peppix-gleamos-1.0-amd64-iso` (artifact ID 18338490265). Log saved at `/tmp/opencode/run-52983966317.log`.
- `52989253625` — ⚠️ build-iso ✅ (6m42s) but boot-test ❌ (4m57s): ISO booted to login in 59.1 s (PEPPIX+GLEAMOS branding shown, gleam-hw-tune ran OK, LightDM starting) but `user`/`live` login rejected → Peppermint live creds are `peplive` (fixed in `7cbab99`).
- `52991245857` — **IN PROGRESS** (started 2026-12-31T15:31:58Z): rebuild + boot-test with peplive credential loop. Watcher log `/tmp/opencode/peppix-run-watch4.log`.

**Local artifact:** download stopped by user at ~33% (artifacts remain on GitHub for 14 days); `dist/` empty. ISO can be re-downloaded later via browser or `gh run download <run-id> -n peppix-gleamos-1.0-amd64-iso -D dist`.

**Build status:**
- ✅ `build-binaries.sh` — succeeded locally (11 binaries; 10 compiled + 1 prebuilt fallback locally) and in cloud (all 11 compiled from source incl. `gleam-wallpaper-daemon` with `libmpv-dev`).
- ✅ `prepare-overlay.sh` — succeeded locally (1,995 files, 142 MB) and in cloud (1,994 files, 139 MB).
- ✅ `remaster-iso.sh` — succeeded in GitHub Actions run 52983966317: squashfs 2,230,276,096 B (zstd), ISO 2,420,817,920 B, BIOS+UEFI El Torito, MBR isohybrid+GPT+APM verified.
- 🟡 ISO artifact — downloaded to `~/os-build/peppix-gleam/dist/peppix-gleamos-1.0-amd64.iso` (download in progress at doc update time) + `SHA256SUMS.txt` + `BUILD-METRICS.txt`. Next: verify sha256, boot test in QEMU/KVM (≤1.5 GB RAM), fill `docs/BENCHMARKS.md`.
- Docs added: `docs/INSTALL.md`, `docs/KNOWN-ISSUES.md`, `docs/RECOVERY.md`, `docs/BENCHMARKS.md`.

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

**Note on Rule 1 vs deliverables:** because big builds must run on GitHub Actions, deliverable 6 should be produced by a cloud workflow (scripts already prepared; needs a workflow YAML + repo push/artifacts). The previous sessions already ran `build-binaries.sh` locally (lightweight single-file compiles) and launched `prepare-overlay.sh` (file copy operations) — future heavy steps (squashfs/ISO build) should move to cloud actions.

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

---

## 6. NEXT STEPS (SUGGESTED ORDER)

1. Watch cloud run `52983278273` (`gh run watch 52983278273`); if it fails, read logs (`gh run view 52983278273 --log-failed`), fix, push (push to main re-triggers workflow). On success download artifact: `gh run download 52983278273 -n peppix-gleamos-1.0-amd64-iso`.
2. Boot the resulting ISO in a VM with ≤1.5 GB RAM (`qemu-system-x86_64 -enable-kvm -m 1536 -cdrom ...`) and verify: LightDM shows Cutefish (Wayland) + Xfce sessions, `cat /run/gleam-tier`, `gleam lite status`, `gleamd` running, `gleam webapps/wallpaper/bench` launch. Fill `docs/BENCHMARKS.md` results table.
3. Copy tested ISO to Ventoy pendrive (`/media/mvp/Ventoy`) only after user approval; test live boot on hardware.
4. Validate `base-packages.list` against Debian Trixie repos (fix duplicates/placeholder names).
5. Optionally register Cutefish packages properly in dpkg or package them as .debs for clean APT management.
6. After every future prompt/task: **append a new entry under "Work Done" in this file and update sections 3–6 accordingly.**

---

## 7. QUICK REFERENCE — KEY COMMANDS

```bash
# Inspect project tree
find ~/os-build/peppix-gleam -maxdepth 3 | sort

# Re-run research docs (already exist)
ls ~/os-build/research/*.md

# Build binaries (lightweight; already succeeded)
bash ~/os-build/peppix-gleam/scripts/build-binaries.sh

# Assemble overlay
bash ~/os-build/peppix-gleam/scripts/prepare-overlay.sh

# Full remaster (HEAVY — per Rule 1, should run in GitHub Actions, not locally)
bash ~/os-build/peppix-gleam/scripts/remaster-iso.sh

# Deliverable output path
~/os-build/peppix-gleam/iso/peppix-gleamos-1.0-amd64.iso
```

---

*This file is the canonical project state document. Coding agents: read first, follow section 0 rules, update after every task.*
