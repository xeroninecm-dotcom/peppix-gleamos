#!/usr/bin/env bash
# PEPPIX + GLEAMOS — Adaptive Hardware Tuner (Lite Mode Default for <=4 GB RAM)
# Based on GleamOS 1.2.3 gleam-hw-tune.sh
# Runs <40ms before display manager. Writes tier to /run/gleam-tier.
set -euo pipefail

RESUME_MODE=0
if [[ "${1:-}" == "--resume" ]]; then
    RESUME_MODE=1
fi

# Total RAM in KiB (used by ZRAM sizing and hardware tiering below)
MEM_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 4000000)

# 1. Linux MGLRU — responsiveness under RAM pressure
if [[ -w /sys/kernel/mm/lru_gen/enabled ]]; then
    echo 7 > /sys/kernel/mm/lru_gen/enabled 2>/dev/null || true
fi

# 2. Transparent Hugepages -> madvise
if [[ -w /sys/kernel/mm/transparent_hugepage/enabled ]]; then
    echo madvise > /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null || true
fi

# 3. CPU frequency governor — high performance on AC/desktop, balanced on battery
PREFER_PERF=1
if compgen -G '/sys/class/power_supply/BAT*' >/dev/null 2>&1; then
    PREFER_PERF=0
    for ac in /sys/class/power_supply/A{C,DP}*/online; do
        [[ -r "$ac" ]] || continue
        [[ "$(cat "$ac" 2>/dev/null)" == "1" ]] && PREFER_PERF=1
    done
fi
for gov_file in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [[ -w "$gov_file" ]] || continue
    avail="${gov_file%/*}/scaling_available_governors"
    [[ -r "$avail" ]] || continue
    if [[ "$PREFER_PERF" == "1" ]] && grep -qw performance "$avail"; then
        echo performance > "$gov_file" 2>/dev/null || true
    elif grep -qw schedutil "$avail"; then
        echo schedutil > "$gov_file" 2>/dev/null || true
    elif grep -qw ondemand "$avail"; then
        echo ondemand > "$gov_file" 2>/dev/null || true
    fi
done

# 3b. ZRAM compressed swap (minimal RAM footprint under pressure; first disk priority)
#     half of RAM, capped at 2 GiB; zstd compression when available.
if [[ ! -e /sys/block/zram0/disksize ]] && command -v modprobe >/dev/null 2>&1; then
    modprobe zram 2>/dev/null || true
fi
if [[ -e /sys/block/zram0/disksize ]] && ! swapon --show=NAME --noheadings 2>/dev/null | grep -qw /dev/zram0; then
    _zsize=$(( MEM_KB * 1024 / 2 ))
    (( _zsize > 2147483648 )) && _zsize=2147483648
    if grep -qw zstd /sys/block/zram0/comp_algorithm 2>/dev/null; then
        echo zstd > /sys/block/zram0/comp_algorithm 2>/dev/null || true
    fi
    if [[ "$(cat /sys/block/zram0/disksize 2>/dev/null || echo 0)" == "0" ]]; then
        echo "$_zsize" > /sys/block/zram0/disksize 2>/dev/null || true
    fi
    mkswap /dev/zram0 >/dev/null 2>&1 && swapon -p 100 /dev/zram0 2>/dev/null || true
fi

# 4. Laptop power tuning (safe — never force USB/Wi-Fi autosuspend)
if ls /sys/class/power_supply/BAT* >/dev/null 2>&1; then
    for alpm in /sys/class/scsi_host/host*/link_power_management_policy; do
        [[ -w "$alpm" ]] && echo med_power_with_dipm > "$alpm" 2>/dev/null || true
    done
    [[ -w /sys/module/snd_hda_intel/parameters/power_save ]] && echo 1 > /sys/module/snd_hda_intel/parameters/power_save 2>/dev/null || true
    [[ -w /sys/module/snd_hda_intel/parameters/power_save_controller ]] && echo Y > /sys/module/snd_hda_intel/parameters/power_save_controller 2>/dev/null || true
fi

# Resume mode stops here
if [[ "$RESUME_MODE" == "1" ]]; then
    exit 0
fi

# 5. Input permissions & /Applications
mkdir -p /Applications
chmod 1777 /Applications 2>/dev/null || true
udevadm control --reload-rules 2>/dev/null || true
udevadm trigger --subsystem-match=input 2>/dev/null || true
for uhome in /home/*; do
    [[ -d "$uhome" ]] || continue
    uname=$(basename "$uhome")
    if id "$uname" >/dev/null 2>&1; then
        if ! id -nG "$uname" 2>/dev/null | grep -qw input; then
            usermod -aG input "$uname" 2>/dev/null || true
        fi
        runuser -u "$uname" -- mkdir -p "$uhome/Applications" 2>/dev/null || true
    fi
done

# 6. Clean Live-ISO artifacts if installed
if [[ ! -d /run/live/medium ]]; then
    rm -f /etc/debian_chroot 2>/dev/null || true
fi

# 7. Audio quirk auto-detection
if grep -qi 'Subsystem Id: 0x10431f8e' /proc/asound/card*/codec* 2>/dev/null; then
    if [[ ! -f /etc/modprobe.d/90-gleam-audio-quirk.conf ]]; then
        printf '# Auto-detected ASUS X515MA Realtek ALC256 mic fix\noptions snd-hda-intel model=alc255-acer\n' \
            > /etc/modprobe.d/90-gleam-audio-quirk.conf
        chmod 0644 /etc/modprobe.d/90-gleam-audio-quirk.conf
    fi
fi

# 8. Hardware tier classification (MEM_KB computed at the top of this script)
LEGACY_GPU=0
MODERN_GPU=0
IS_VM=0

if command -v systemd-detect-virt >/dev/null 2>&1; then
    systemd-detect-virt --vm --quiet 2>/dev/null && IS_VM=1
fi
if [[ "$IS_VM" == "0" && -r /sys/class/dmi/id/product_name ]]; then
    grep -qiE 'VirtualBox|VMware|QEMU|KVM|Bochs|Parallels|Hyper-V' /sys/class/dmi/id/product_name 2>/dev/null && IS_VM=1
fi

for dev in /sys/bus/pci/devices/*; do
    [[ -r "$dev/class" ]] || continue
    cls=$(cat "$dev/class" 2>/dev/null || true)
    case "$cls" in
        0x03*)
            ven=$(cat "$dev/vendor" 2>/dev/null || true)
            did=$(cat "$dev/device" 2>/dev/null || true)
            if [[ "$ven" == "0x8086" ]]; then
                case "$did" in
                    0x0042|0x0046|0x2a*|0x2e*|0x29*|0x010*|0x011*|0x012*|0x0f31|0x22b0|0x22b1)
                        LEGACY_GPU=1 ;;
                    *) MODERN_GPU=1 ;;
                esac
            elif [[ "$ven" == "0x10de" ]]; then
                case "$did" in
                    0x04*|0x06*|0x08*|0x0a*) LEGACY_GPU=1 ;;
                    0x0c*|0x0e*|0x10*|0x11*|0x12*) LEGACY_GPU=1 ;;
                    *) MODERN_GPU=1 ;;
                esac
            elif [[ "$ven" == "0x1002" ]]; then
                MODERN_GPU=1
            fi
            ;;
    esac
done

if [[ "$MODERN_GPU" == "1" ]]; then
    LEGACY_GPU=0
fi

TIER="balanced"
LOW_SPEC=0
if [[ "$IS_VM" == "1" ]]; then
    TIER="vm-fast"; LOW_SPEC=1; touch /run/gleam-vm
elif [[ "$MEM_KB" -le 1700000 ]]; then
    TIER="feather"; LOW_SPEC=1
elif [[ "$LEGACY_GPU" == "1" ]]; then
    TIER="legacy-gpu"; LOW_SPEC=1
elif [[ "$MEM_KB" -le 2621440 ]]; then
    TIER="balanced"; LOW_SPEC=1
elif [[ "$MEM_KB" -ge 6500000 ]]; then
    TIER="ultra"
elif [[ "$MEM_KB" -le 4194304 ]]; then
    # 4 GB or less — Lite Mode default per project requirement
    TIER="legacy-gpu"; LOW_SPEC=1
fi

if [[ "$LEGACY_GPU" == "1" ]]; then touch /run/gleam-legacy-gpu; fi

# High-performance defaults: Lite Mode (glass effects OFF, live wallpapers OFF,
# reduced transparency ON) is ON for EVERY hardware tier. Users can opt out
# persistently with `sudo gleam lite off` (writes /etc/gleam/lite-mode.conf).
if [[ -f /etc/gleam/lite-mode.conf ]] && grep -qE '^[[:space:]]*LITE_MODE=off' /etc/gleam/lite-mode.conf; then
    LOW_SPEC=0
else
    LOW_SPEC=1
fi

printf '%s\n' "$TIER" > /run/gleam-tier

# Lite Mode: reduce transparency on low-spec hardware
apply_reduce_transparency() {
    local cfg="$1"
    if [[ -f "$cfg" ]]; then
        awk '
        /^[[:space:]]*\[/ { appearance = ($0 ~ /^[[:space:]]*\[Appearance\][[:space:]]*$/) }
        appearance && /^[[:blank:]]*ReduceTransparency[[:blank:]]*=/ { found = 1; exit }
        END { exit !found }
        ' "$cfg" && return 0
    fi
    mkdir -p "$(dirname "$cfg")"
    if [[ ! -f "$cfg" ]]; then
        printf '[Appearance]\nReduceTransparency=true\n' > "$cfg"
    elif grep -q '^[[:space:]]*\[Appearance\][[:space:]]*$' "$cfg"; then
        sed -i '/^[[:space:]]*\[Appearance\][[:space:]]*$/a ReduceTransparency=true' "$cfg"
    else
        printf '\n[Appearance]\nReduceTransparency=true\n' >> "$cfg"
    fi
}

if [[ "$LOW_SPEC" == "1" ]]; then
    touch /run/gleam-low-spec
    for uhome in /home/*; do
        [[ -d "$uhome" ]] || continue
        uname=$(basename "$uhome")
        id "$uname" >/dev/null 2>&1 || continue
        runuser -u "$uname" -- bash -c '
            [ ! -f "$1/.config/gleam/manual-glass" ] || exit 0
            mkdir -p "$1/.config/cutefish"
            printf "[Mouse]\nnaturalScroll=false\n\n[Appearance]\nReduceTransparency=true\nContinuousCorners=false\n" > "$1/.config/cutefish/services.conf"
            mkdir -p "$1/.config/gtk-3.0" "$1/.config/cutefish"
            if [ -f "$1/.config/gtk-3.0/settings.ini" ]; then
                if grep -q "^gtk-enable-animations=" "$1/.config/gtk-3.0/settings.ini"; then
                    sed -i "s/^gtk-enable-animations=.*/gtk-enable-animations=false/" "$1/.config/gtk-3.0/settings.ini"
                else
                    printf "[Settings]\ngtk-enable-animations=false\n" >> "$1/.config/gtk-3.0/settings.ini"
                fi
            else
                printf "[Settings]\ngtk-enable-animations=false\n" > "$1/.config/gtk-3.0/settings.ini"
            fi
            _sh="$1/.config/cutefish/shell.conf"
            if [ ! -f "$_sh" ]; then
                printf "[Dock]\nDirection=1\nEdgeMargins=8\nIconSize=48\nMagnifiedIconSize=48\nMinimizeEffect=0\nMinimizedArea=true\nStyle=1\nVisibility=0\n" > "$_sh"
            else
                if grep -q "^Style=" "$_sh"; then sed -i "s/^Style=.*/Style=1/" "$_sh"; else printf "\nStyle=1\n" >> "$_sh"; fi
                if grep -q "^MagnifiedIconSize=" "$_sh"; then sed -i "s/^MagnifiedIconSize=.*/MagnifiedIconSize=48/" "$_sh"; else printf "MagnifiedIconSize=48\n" >> "$_sh"; fi
                if grep -q "^MinimizeEffect=" "$_sh"; then sed -i "s/^MinimizeEffect=.*/MinimizeEffect=0/" "$_sh"; else printf "MinimizeEffect=0\n" >> "$_sh"; fi
            fi
        ' bash "$uhome" || true
    done
fi

# Safety swapfile on <=1.6 GB RAM installed disks (never on a live medium)
if [[ "$MEM_KB" -le 1700000 && ! -d /run/live/medium ]]; then
    if [[ ! -f /swapfile ]] && [[ "$(df -Pm / | awk 'NR==2{print $4}')" -gt 3000 ]]; then
        fallocate -l 1G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none
        chmod 0600 /swapfile
        mkswap /swapfile >/dev/null 2>&1 && swapon -p 10 /swapfile 2>/dev/null || true
    fi
fi

echo "PEPPIX-GLEAMOS: Tier=$TIER RAM=${MEM_KB}KB LiteMode=$LOW_SPEC PerfMode=high Glass=off"