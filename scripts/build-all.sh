#!/usr/bin/env bash
# PEPPIX + GLEAMOS — Full reproducible build
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "### Step 1/3: compile GleamOS native C binaries from source"
bash "$ROOT/scripts/build-binaries.sh"

echo "### Step 2/3: assemble overlay (Cutefish + GleamOS components + configs)"
bash "$ROOT/scripts/prepare-overlay.sh"

echo "### Step 3/3: remaster Peppermint ISO"
bash "$ROOT/scripts/remaster-iso.sh"

echo "### Build complete: $ROOT/iso/peppix-gleamos-1.0-amd64.iso"
