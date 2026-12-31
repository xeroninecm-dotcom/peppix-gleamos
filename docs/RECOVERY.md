# RECOVERY INSTRUCTIONS — PEPPIX + GLEAMOS

Nothing in this project ever modifies your existing SparkyLinux installation or formats disks during preparation. If a live session or test install misbehaves, use these steps.

## 1. Live USB boot fails or black screen

1. Reboot and at the Ventoy menu choose the normal entry (not "grub2 mode" unless BIOS mode fails with a boot error).
2. In the Peppermint live boot menu, choose **safe graphics / nomodeset** if a legacy GPU has display problems:
   - Edit the boot entry (press `e` in GRUB menu or Tab in ISOLINUX) and append `nomodeset` to the kernel command line.
3. If the ISO doesn't appear/boot at all, re-copy it to Ventoy and verify checksum:
   ```bash
   sha256sum /media/mvp/Ventoy/peppix-gleamos-1.0-amd64.iso
   ```

## 2. Cutefish session fails after login — return to Xfce

- At LightDM login screen, click the **session selector** (top-right/gear icon) and choose **Xfce Session** or **Peppermint** — the base Peppermint desktop is intact.
- From a TTY (Ctrl+Alt+F3), disable only the Cutefish session entry without touching the system:
  ```bash
  sudo mv /usr/share/wayland-sessions/cutefish-wayland.desktop /usr/share/wayland-sessions/cutefish-wayland.desktop.disabled
  sudo systemctl reboot
  ```

## 3. Lite Mode / hardware tuner problems

- Check tier: `cat /run/gleam-tier`
- Toggle Lite Mode manually: `gleam lite on|off|toggle`
- If `gleam-hw-tune.service` blocks boot or misbehaves:
  - Boot in recovery/another TTY, then:
    ```bash
    sudo systemctl disable --now gleam-hw-tune.service
    ```
  - Or from live USB, mount the installed root partition and remove
    `/etc/systemd/system/multi-user.target.wants/gleam-hw-tune.service`.
- Reset user configs:
  ```bash
  mv ~/.config/cutefish ~/.config/cutefish.bak
  rm -f ~/.config/gleam/manual-glass
  ```

## 4. Restore broken bootloader (installed system)

Boot any live Linux USB (including the Peppermint/PEPPIX live ISO), find the installed root partition (`lsblk`), mount and chroot:

```bash
sudo mount /dev/sdXN /mnt          # replace sdXN with your installed root partition
sudo mount --bind /dev  /mnt/dev
sudo mount --bind /proc /mnt/proc
sudo mount --bind /sys  /mnt/sys
sudo chroot /mnt
grub-install /dev/sdX              # the disk you installed on (NOT your Ventoy USB!)
update-grub
exit
```

For UEFI systems also mount the EFI partition (e.g. `/dev/sdX1` → `/mnt/boot/efi`) before chroot.

> Warning: pick the right disk. Do not run `grub-install` on `/dev/sdb` if `/dev/sdb` is your Ventoy USB unless you intend to make it a boot disk.

## 5. Rollback of an installed system (if using Gleam Updater snapshots)

- Gleam Updater creates pre-update snapshots and supports one-click rollback:
  ```bash
  gleam update rollback
  ```
- If the system won't boot, boot the live ISO, mount the root partition, and inspect `/var/backups/gleam` or `~/.local/share/gleam/` snapshots for manual restore.

## 6. Emergency: your SparkyLinux system data

No PEPPIX scripts write to `/` of the host or to `/dev/sda`. Mounting ISOs is read-only. If you ever suspect a change, your SparkyLinux install remains bootable via its own GRUB entry; do not run installers against its partitions.

## 7. Cloud build recovery

If the GitHub Actions workflow fails:
- Download the job logs; common causes: ISO URL changed (update `peppermint_iso_url` / `gleamos_iso_url` inputs), missing dev package, or script path issue.
- Re-run just the failed job from the Actions UI.
- Revert candidate: previous successful artifact remains downloadable for 14 days (retention setting).
