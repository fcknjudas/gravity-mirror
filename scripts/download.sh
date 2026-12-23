#!/bin/sh
# Download the mirrored Gravity Linux image from GitHub Releases and assemble a
# local mirror directory usable with:
#   gravity-installer --tui --catalog mirror/installer/installer_data.json --repository mirror
# SPDX-License-Identifier: MIT
set -eu

REPO_DIR=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
BASE=${MIRROR_BASE:-https://github.com/fcknjudas/gravity-mirror/releases/download/gravity-44-kde-20261213}
WORK="$REPO_DIR/.work"
MIRROR="$REPO_DIR/mirror"
KEEP_PARTS=0
IMAGE="gravity-44-kde-20261213T090621Z.zip"

usage() {
    cat <<USAGE
Usage: $0 [--work DIR] [--mirror DIR] [--keep-parts]

Downloads the chunks and installer artifacts from GitHub Releases, verifies
every SHA-256, and assembles:
  mirror/os/$IMAGE
  mirror/boot/m1n1.bin (+ .sha256)
  mirror/installer/installer_data.json, installer-0.1.8.tar.gz (+ .sha256), latest

Needs ~6.3 GB free and a network connection to github.com.
Environment:
  MIRROR_BASE  release download base URL (default: this repo's release)
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --work) [ $# -ge 2 ] || { echo "--work needs a value" >&2; exit 2; }; WORK=$2; shift 2 ;;
        --mirror) [ $# -ge 2 ] || { echo "--mirror needs a value" >&2; exit 2; }; MIRROR=$2; shift 2 ;;
        --keep-parts) KEEP_PARTS=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    else
        shasum -a 256 "$1" | awk '{print $1}'
    fi
}

for tool in curl tar awk; do
    command -v "$tool" >/dev/null 2>&1 || { echo "Missing required tool: $tool" >&2; exit 1; }
done

SUMS="$REPO_DIR/SHA256SUMS"
[ -f "$SUMS" ] || { echo "Missing $SUMS (clone the whole repository)" >&2; exit 1; }
expected_for() {
    awk -v name="$1" '$2 == name { print $1; found = 1; exit } END { if (!found) exit 1 }' "$SUMS"
}
hash_ok() {
    [ -f "$1" ] && [ "$(sha256 "$1")" = "$2" ]
}

mkdir -p "$WORK/parts" "$MIRROR/os" "$MIRROR/boot" "$MIRROR/installer"

fetch_asset() {
    asset=$1 dest=$2
    expected=$(expected_for "$asset") || { echo "No checksum for $asset in SHA256SUMS" >&2; exit 1; }
    if hash_ok "$dest" "$expected"; then
        echo "ok      $asset"
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    rm -f "$dest" "$dest.tmp"
    attempt=1
    while [ "$attempt" -le 3 ]; do
        echo "fetch   $asset (attempt $attempt)"
        if [ -t 2 ]; then progress=--progress-bar; else progress=--no-progress-meter; fi
        if curl -fL --retry 5 --retry-delay 3 --connect-timeout 30 --speed-time 90 --speed-limit 1024 \
                "$progress" -C - -o "$dest.tmp" "$BASE/$asset" && [ "$(sha256 "$dest.tmp")" = "$expected" ]; then
            mv -f "$dest.tmp" "$dest"
            echo "verified $asset"
            return 0
        fi
        rm -f "$dest.tmp"
        attempt=$((attempt + 1))
    done
    echo "ERROR: failed to download or verify $asset" >&2
    exit 1
}

# Small installer/boot files.
fetch_asset installer-0.1.8.tar.gz        "$MIRROR/installer/installer-0.1.8.tar.gz"
fetch_asset installer-0.1.8.tar.gz.sha256 "$MIRROR/installer/installer-0.1.8.tar.gz.sha256"
fetch_asset latest                        "$MIRROR/installer/latest"
fetch_asset installer_data.json           "$MIRROR/installer/installer_data.json"
fetch_asset m1n1.bin                      "$MIRROR/boot/m1n1.bin"
fetch_asset m1n1.bin.sha256               "$MIRROR/boot/m1n1.bin.sha256"
fetch_asset "$IMAGE.sha256"               "$MIRROR/os/$IMAGE.sha256"
cp -f "$SUMS" "$MIRROR/SHA256SUMS"

# The image is split into GitHub Release assets under 2 GiB each. Chunks are
# verified individually, then appended one at a time; each consumed chunk is
# deleted immediately so the disk never needs two full image copies.
ZIP="$MIRROR/os/$IMAGE"
image_expected=$(awk 'NR == 1 { print $1 }' "$MIRROR/os/$IMAGE.sha256")
[ "${#image_expected}" = 64 ] || { echo "Invalid $IMAGE.sha256" >&2; exit 1; }
if hash_ok "$ZIP" "$image_expected"; then
    echo "ok      $IMAGE (already assembled)"
else
    rm -f "$ZIP" "$ZIP.tmp"
    : > "$ZIP.tmp"
    for part in \
        "$IMAGE.part-00" \
        "$IMAGE.part-01" \
        "$IMAGE.part-02" \
        "$IMAGE.part-03"
    do
        part_cache="$WORK/parts/$part"
        fetch_asset "$part" "$part_cache"
        cat "$part_cache" >> "$ZIP.tmp"
        if [ "$KEEP_PARTS" = 0 ]; then rm -f "$part_cache"; fi
    done
    actual=$(sha256 "$ZIP.tmp")
    if [ "$actual" != "$image_expected" ]; then
        echo "ERROR: assembled image checksum mismatch" >&2
        echo "  expected: $image_expected" >&2
        echo "  actual:   $actual" >&2
        rm -f "$ZIP.tmp"
        exit 1
    fi
    mv -f "$ZIP.tmp" "$ZIP"
    echo "verified $IMAGE"
fi

echo
echo "Local mirror is ready: $MIRROR"
echo "Next step on Apple Silicon macOS: ./scripts/install-macos.sh --mirror \"$MIRROR\""
