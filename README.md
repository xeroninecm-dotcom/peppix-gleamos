# PEPPIX + GLEAMOS

A custom Linux distribution combining **Peppermint OS** (Debian 13 Trixie + Xfce foundation) with selectively integrated **GleamOS** components — Cutefish desktop, Gleam Spotlight, Wallpaper Studio, Web Apps, Updater, Welcome, system health tools, and hardware-adaptive **Lite Mode** (default ON on ≤ 4 GB RAM).

- Reference project: https://github.com/Spidermonkey1234/gleam-os (MIT)
- Foundation ISO: Peppermint OS Debian Trixie amd64
- Target hardware: 4 GB RAM class PCs (built/tested on Intel Celeron N3060, 3.7 GB RAM)

## ⚠️ READ FIRST — project rules

Every coding agent **must read [`PROJECT_STATE.md`](PROJECT_STATE.md) before doing anything**. Key rules:

1. **NO local heavy builds.** Only lightweight tasks on this device; heavy builds (ISO, squashfs, full compiles) run in **GitHub Actions**.
2. Never modify SparkyLinux or format/partition disks.
3. Mount ISOs read-only; never write to the Ventoy pendrive unless explicitly asked.
4. All work under the project tree; update `PROJECT_STATE.md` after every prompt.
5. Lite Mode default ON for ≤ 4 GB RAM; preserve APT/networking/audio/hardware/app compatibility.
6. Selective integration only — never copy the complete GleamOS root filesystem.

## Build (cloud)

Push to `main` or run the workflow manually:

**Actions → "Build PEPPIX + GLEAMOS ISO" → Run workflow**

- Inputs (optional): `peppermint_iso_url`, `gleamos_iso_url`
- Artifact: `peppix-gleamos-1.0-amd64-iso` (ISO + `SHA256SUMS.txt` + `BUILD-METRICS.txt`)

## Repository layout

```
├── .github/workflows/build-iso.yml   # cloud ISO build (Rule 1)
├── config/                           # PEPPIX config overlays (systemd, autostart, skel, grub, cutefish)
├── docs/                             # INSTALL, KNOWN-ISSUES, RECOVERY, BENCHMARKS
├── packages/base-packages.list       # package seed/reference list
├── scripts/
│   ├── build-binaries.sh             # compile GleamOS native C binaries
│   ├── prepare-overlay.sh            # assemble overlay (Cutefish + GleamOS + configs)
│   ├── remaster-iso.sh               # squashfs + xorriso hybrid BIOS/UEFI ISO
│   ├── build-all.sh                  # full local pipeline (not for this PC — heavy)
│   └── gleam-cli                     # unified `gleam` CLI (installed to /usr/local/bin/gleam)
├── source/                           # GleamOS C sources + Cutefish Wayland protocol XMLs
└── PROJECT_STATE.md                  # canonical state + full work history
```

## Documentation

- [`docs/INSTALL.md`](docs/INSTALL.md)
- [`docs/KNOWN-ISSUES.md`](docs/KNOWN-ISSUES.md)
- [`docs/RECOVERY.md`](docs/RECOVERY.md)
- [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md)

## Licenses / credits

- GleamOS C sources and components: MIT — see `source/LICENSE`, https://github.com/Spidermonkey1234/gleam-os
- Cutefish desktop packages: from Cutefish OS packages as shipped in GleamOS
- Peppermint OS base: Debian ecosystem licenses
