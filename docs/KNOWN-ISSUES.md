# KNOWN ISSUES — PEPPIX + GLEAMOS 1.0

Status date: 2026-12-31

1. **Boot test / benchmarks still evolving.** Cloud ISO build succeeded (run `52983966317`); QEMU boot test run `52989253625` booted to the branded login prompt in 59.1 s (TCG) but used the wrong live credential (`user` instead of `peplive`). Login/no-password boot-test fixes are pushed, but the next ISO build is **manual-only** and waits for the user's approval (Rule 2). Runtime RAM benchmarks are still pending that approved run.
2. **Cutefish packages are files-only overlay (not registered in dpkg).**
   - The 25 Cutefish packages were copied from the GleamOS root by their dpkg `.list` files.
   - Reason: two virtual ABI deps (`qt6-base-private-abi`, `qt6-declarative-private-abi`) are absent from Peppermint's dpkg DB even though Qt6 base is installed.
   - Consequence: `dpkg -l | grep cutefish` does not list them and `apt` does not upgrade/remove them. They can still conflict-free run because Debian/Qt6/glibc versions match.
   - Fix path: add `Provides:` stanzas or package them as .debs in a proper APT repo.
3. **`gleam-wallpaper-daemon` prebuilt fallback locally.**
   - Local host lacks `libmpv-dev` headers; `build-binaries.sh` falls back to the prebuilt GleamOS 1.2.8 daemon and bundles `libmpv.so.2*` into the overlay.
   - Cloud workflow installs `libmpv-dev` and compiles it from source; local `build/bin` has the prebuilt copy.
4. **Squashfs compression is zstd level 19 with 1 MiB blocks** (Peppermint original was xz; earlier PEPPIX builds used zstd level 12 / 256K). Initrd contains libzstd and Debian kernels support squashfs zstd; if a specific bootloader/initrd fails, re-run with `SQUASH_COMP=xz` (the remaster handles xz flags too). Level 19 compression makes the cloud build longer (~15–25 min).
5. **`packages/base-packages.list` is unvalidated.** Some entries are placeholders/duplicated (e.g. `gparted` twice, `socket-activated-printing`, `polkit-kde-agent-1`, `darling`, `update-manager`). This list is a seed/reference for future APT-based builds — the current overlay/remaster path does not use it.
6. **Plymouth Cutefish theme files were copied with cutefish packages but the default Plymouth theme was NOT activated** (GRUB/Plymouth theme switch not applied). Avoids breaking the working Peppermint boot splash.
7. **Display manager:** Peppermint's LightDM is kept (the `cutefish-dm` service is present in cutefish packages but not enabled as DM). LightDM autologins to **Cutefish (Wayland)** (`autologin-session=cutefish-wayland`); there is no session menu during autologin. Switch sessions with `gleam session xfce` or `gleam session cutefish` (writes `/etc/lightdm/lightdm.conf.d/60-peppix-gleam-session.conf` and restarts LightDM). If Cutefish fails to start on a GPU, boot to a TTY (or rescue) and run `gleam session xfce`.
8. **Hotkey conflicts:** `gleamd` binds Win, Win+V, Win+B, Win+G, Win+Shift+S etc. Xfce's own shortcuts may conflict; rebind Xfce shortcuts or use Xfce session without gleamd autostart if needed.
9. **Peppermint "Ice" web-app tool was not found in the extracted ISO** (it may be a post-install package). GleamOS `gleam-webapps-ui` is the primary web-app solution.
10. **Overlay script bug fixed:** earlier `cp -a --parents` copied directory entries from dpkg `.list` files recursively (`/usr/share`, `/usr/lib`); now directories are skipped (`prepare-overlay.sh` copies only files/symlinks). Overlay final size ~142 MB / 1,995 files.
11. **`remote` temp output** — overlay script currently uses `$ROOT/build/overlay`; in cloud workflow the repo tree must be the project root (scripts/ config/ source/ .github/ at repo root).
12. **GleamOS versions:** local reference extract is 1.2.8; cloud workflow defaults to latest GleamOS release ISO (currently 1.3.0) for Cutefish packages. Differences should be checked if the build breaks; pin `gleamos_iso_url` input to the v1.2.8 asset if needed.
13. **`config/apt`, `overlays/`, `docs/` placeholders** — `config/apt` and `overlays/` are empty scaffolding.
14. **Benchmarks pending next approved build** — see `docs/BENCHMARKS.md` for methodology, current build-side metrics and the 59.1 s QEMU TCG boot-to-login measurement from run `52989253625`.

15. **No-password / no-lock-screen defaults are intentional (security note).** By design there are no passwords, no lock screen, passwordless `sudo`/polkit, and an enabled `root` account (empty password) on live and installed systems. Do not use this image on shared or untrusted machines. The installer may still display password fields; `gleam-firstboot.service` clears the installed user's and root's passwords and enables autologin on the first boot from disk.

16. **ISO slimming trade-offs (`scripts/slim-rootfs.sh`) — intentional, to get the ISO under 2 GB.** The remaster removes/replaces:
    - Six of seven `Tela-circle*` icon theme variants: the removed variant directories become symlinks to `Tela-circle` (any theme name still resolves; non-default variants show the canonical colour set).
    - Non-English translations (`/usr/share/locale` keeps `en*`, `C`, `POSIX`), plus `/usr/share/doc`, `/usr/share/man`, `/usr/share/info`, `/usr/share/help`, `/usr/share/gtk-doc`, `/usr/share/lintian` contents — English UI only; install `locales-all`/`manpages`/`doc-*` via APT if needed.
    - APT lists and binary package caches (`/var/lib/apt/lists/*`, `/var/cache/apt/*`, `/var/log/*`, `/tmp/*`) — refreshed automatically by `apt update`.
    - Non-x86 firmware `/usr/lib/firmware/qcom` (Qualcomm ARM SoC firmware) and `/usr/lib/firmware/netronome` (Netronome SmartNICs) — **not used by x86_64 PCs**; all Intel/AMD GPU, Wi-Fi, Ethernet, Bluetooth, audio and webcam firmware is kept. If the ISO is ever used on ARM hardware, restore `firmware-qcom`/`linux-firmware`.
    - `/usr/share/pocketsphinx` speech-recognition acoustic model (unused by the desktop).
    Hardware support for x86 PCs and all desktop apps remain intact. `BUILD-METRICS.txt` reports `iso_under_2gb`; the boot test records `iso_under_2gb` and `iso_bytes`.

17. **No glass style is the default (high-performance mode).** Cutefish runs flat (`ReduceTransparency=true`, `ContinuousCorners=false`, flat non-floating dock `Style=1`, no magnification, no minimize animation), GTK animations are off, Xfce compositing is off (`xfwm4.xml`), live wallpapers are paused, Lite Mode is ON on every tier, and the CPU governor is `performance` on AC/desktop (`schedutil` on battery). Users who want the Liquid Glass look can opt in with `gleam lite off` (persists; `gleam lite on` restores). `gleam glass` remains available for dock/appearance tweaking.
