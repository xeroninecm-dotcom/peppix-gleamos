#!/usr/bin/env bash
# PEPPIX + GLEAMOS — Build GleamOS native C binaries from source
# Compiles against system GTK3/gio/Wayland dev libs (no chroot, no host package installs).
# If libmpv dev headers are missing, falls back to the prebuilt wallpaper daemon + libmpv
# extracted from the GleamOS ISO (see GLEAM_ROOT below).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/source"
PROTO="$SRC/protocols"
BUILD="$ROOT/build"
GEN="$BUILD/proto-gen"
OUT="$BUILD/bin"
GLEAM_ROOT="${GLEAM_ROOT:-/home/mvp/os-build/gleam-root}"
CFLAGS="${CFLAGS:--O2 -Wall -Wextra -Werror=implicit-function-declaration}"
WAYLAND_PROTOCOLS="${WAYLAND_PROTOCOLS:-/usr/share/wayland-protocols}"

mkdir -p "$GEN" "$OUT"

echo "== [1/4] Generating Wayland protocol glue =="
scanner() { # name xml
    wayland-scanner client-header "$2" "$GEN/$1-client-protocol.h"
    wayland-scanner private-code  "$2" "$GEN/$1-client-protocol.c"
}
scanner xdg-shell             "$WAYLAND_PROTOCOLS/stable/xdg-shell/xdg-shell.xml"
scanner cutefish-shell-v1     "$PROTO/cutefish-shell-v1.xml"
scanner cutefish-surface-blur-v1 "$PROTO/cutefish-surface-blur-v1.xml"
scanner cutefish-window-hints-v1 "$PROTO/cutefish-window-hints-v1.xml"

CFLAGS_LIST=($CFLAGS)
GTK_CFLAGS=$(pkg-config --cflags gtk+-3.0)
GTK_LIBS=$(pkg-config --libs gtk+-3.0)
GIO_CFLAGS=$(pkg-config --cflags gio-2.0)
GIO_LIBS=$(pkg-config --libs gio-2.0)
WL_CFLAGS=$(pkg-config --cflags wayland-client)
WL_LIBS=$(pkg-config --libs wayland-client)

echo "== [2/4] Compiling GTK3/gio binaries =="
compile() { # name cfile extra_flags...
    local name="$1"; shift
    local cfile="$1"; shift
    echo "  [gcc] $name"
    gcc "${CFLAGS_LIST[@]}" -I"$GEN" -o "$OUT/$name" "$SRC/$cfile" "$@"
}
compile gleamd               gleamd.c               $GIO_CFLAGS $GIO_LIBS
compile gleam-glass-ui       gleam-glass-ui.c       $GTK_CFLAGS $GTK_LIBS -lm
compile gleam-store-ui       gleam-store-ui.c       $GTK_CFLAGS $GTK_LIBS
compile gleam-update-ui      gleam-update-ui.c      $GTK_CFLAGS $GTK_LIBS
compile gleam-webapps-ui     gleam-webapps-ui.c     $GTK_CFLAGS $GTK_LIBS
compile gleam-boot-ui        gleam-boot-ui.c        $GTK_CFLAGS $GTK_LIBS
compile gleam-bench-ui       gleam-bench-ui.c       $GTK_CFLAGS $GTK_LIBS -lm
compile gleam-welcome-ui     gleam-welcome-ui.c     $GTK_CFLAGS $GTK_LIBS
compile gleam-wallpaper-ui   gleam-wallpaper-ui.c   $GTK_CFLAGS $WL_CFLAGS $GTK_LIBS $WL_LIBS -lm

echo "== [3/4] Compiling cf-spotlight-ui (Wayland) =="
gcc "${CFLAGS_LIST[@]}" -I"$GEN" -o "$OUT/cf-spotlight-ui" \
    "$SRC/cf-spotlight-ui.c" \
    "$GEN/cutefish-surface-blur-v1-client-protocol.c" \
    "$GEN/cutefish-window-hints-v1-client-protocol.c" \
    $GTK_CFLAGS $WL_CFLAGS $GTK_LIBS $WL_LIBS -lm

echo "== [4/4] gleam-wallpaper-daemon (needs libmpv dev) =="
if pkg-config --exists mpv wayland-egl egl glesv2 2>/dev/null; then
    echo "  [gcc] gleam-wallpaper-daemon (from source)"
    MPV_CFLAGS=$(pkg-config --cflags mpv wayland-client wayland-egl egl glesv2)
    MPV_LIBS=$(pkg-config --libs mpv wayland-client wayland-egl egl glesv2)
    gcc "${CFLAGS_LIST[@]}" -I"$GEN" -o "$OUT/gleam-wallpaper-daemon" \
        "$SRC/gleam-wallpaper-daemon.c" \
        "$GEN/xdg-shell-client-protocol.c" \
        "$GEN/cutefish-shell-v1-client-protocol.c" \
        $MPV_CFLAGS $MPV_LIBS
else
    echo "  libmpv dev headers missing — using prebuilt daemon from extracted GleamOS ISO"
    PREBUILT="$GLEAM_ROOT/usr/libexec/cutefish-compat/gleam-wallpaper-daemon"
    if [[ ! -f "$PREBUILT" ]]; then
        echo "  ERROR: prebuilt $PREBUILT not found; daemon will be omitted" >&2
    else
        cp -f "$PREBUILT" "$OUT/gleam-wallpaper-daemon"
        chmod 0755 "$OUT/gleam-wallpaper-daemon"
        # Bundle libmpv runtime so the overlay carries what the daemon needs
        mkdir -p "$BUILD/fallback-libs"
        for lib in "$GLEAM_ROOT"/usr/lib/x86_64-linux-gnu/libmpv.so.2*; do
            [[ -e "$lib" ]] && cp -a "$lib" "$BUILD/fallback-libs/" || true
        done
    fi
fi

echo "== Stripping & verifying =="
for b in "$OUT"/*; do
    [[ -f "$b" ]] || continue
    strip "$b" 2>/dev/null || true
    if ldd "$b" 2>/dev/null | grep -q "not found"; then
        echo "  WARN: $b has unresolved libraries:"
        ldd "$b" | grep "not found" || true
    fi
    printf '  %-28s %s\n' "$(basename "$b")" "$(stat -c %s "$b") bytes"
done
echo "BUILD-BINARIES-DONE: $(ls "$OUT" | wc -l) binaries in $OUT"
