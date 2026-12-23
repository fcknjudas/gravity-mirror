#!/bin/sh
# One-command Gravity Linux install from the GitHub mirror.
#   curl -fsSL https://raw.githubusercontent.com/fcknjudas/gravity-mirror/main/install.sh | sh
# Optional arguments are passed to scripts/install-macos.sh, e.g. --gui.
# SPDX-License-Identifier: MIT
set -eu

ARCHIVE_URL=${GRAVITY_MIRROR_ARCHIVE:-https://github.com/fcknjudas/gravity-mirror/archive/refs/heads/main.tar.gz}
MIRROR_DIR=${GRAVITY_MIRROR_DIR:-$HOME/gravity-mirror}

usage() {
    cat <<USAGE
One-command Gravity Linux installer (from the GitHub mirror)

Usage:
  curl -fsSL https://raw.githubusercontent.com/fcknjudas/gravity-mirror/main/install.sh | sh
  curl -fsSL https://raw.githubusercontent.com/fcknjudas/gravity-mirror/main/install.sh | sh -s -- --gui

What it does:
  1. downloads this repository to \$HOME/gravity-mirror (override with GRAVITY_MIRROR_DIR);
  2. downloads and verifies the Gravity Linux 44 KDE (20261213) image parts from
     GitHub Releases (about 6 GB) into \$MIRROR_DIR/mirror;
  3. runs the official Gravity Installer 0.1.8 in the terminal TUI against the
     local mirror (no cdn.gravitylinux.org downloads).

Must be run on Apple Silicon macOS. The installer will ask for your macOS
administrator password and shrink the macOS partition. Back up your Mac first.
See https://github.com/fcknjudas/gravity-mirror for manual steps and hashes.
USAGE
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then usage; exit 0; fi

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: run this on macOS on the Apple Silicon Mac where Gravity will be installed." >&2
    exit 1
fi
if [ "$(uname -m)" != "arm64" ]; then
    echo "ERROR: Gravity Linux requires an Apple Silicon (arm64) Mac." >&2
    exit 1
fi

if [ ! -x "$MIRROR_DIR/scripts/install-macos.sh" ]; then
    if [ -e "$MIRROR_DIR" ]; then
        echo "ERROR: $MIRROR_DIR exists but is not a gravity-mirror checkout." >&2
        echo "Move it away or set GRAVITY_MIRROR_DIR to another path." >&2
        exit 1
    fi
    parent=$(dirname "$MIRROR_DIR")
    mkdir -p "$parent"
    tmp=$(mktemp -d "$parent/.gravity-mirror.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    echo "Downloading gravity-mirror scripts from GitHub..."
    if ! curl -fsSL --retry 5 --retry-delay 3 "$ARCHIVE_URL" | tar -xz -C "$tmp"; then
        echo "ERROR: could not download or unpack gravity-mirror scripts." >&2
        exit 1
    fi
    src=""
    for d in "$tmp"/*; do
        if [ -x "$d/scripts/install-macos.sh" ]; then src=$d; break; fi
    done
    if [ -z "$src" ]; then
        echo "ERROR: downloaded archive does not contain scripts/install-macos.sh." >&2
        exit 1
    fi
    mv "$src" "$MIRROR_DIR"
    rm -rf "$tmp"
    trap - EXIT HUP INT TERM
fi

exec "$MIRROR_DIR/scripts/install-macos.sh" --mirror "$MIRROR_DIR/mirror" "$@"
