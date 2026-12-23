#!/bin/sh
# Install Gravity Linux on an Apple Silicon Mac using the local GitHub mirror.
# Runs the official Gravity Installer 0.1.8 from the mirror with local catalog
# and repository overrides, so no cdn.gravitylinux.org download is needed.
# SPDX-License-Identifier: MIT
set -eu

REPO_DIR=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
MIRROR="$REPO_DIR/mirror"
IMAGE="gravity-44-kde-20261213T090621Z.zip"
MODE=tui

usage() {
    cat <<USAGE
Usage: $0 [--mirror DIR] [--gui]

Builds the local mirror if needed (calls scripts/download.sh), extracts the
official Gravity Installer 0.1.8 from the mirror, and starts it with:
  --catalog <mirror>/installer/installer_data.json --repository <mirror>

  --mirror DIR   use an existing local mirror directory (default: ./mirror)
  --gui          try the graphical installer instead of the terminal TUI
  -h, --help     show this help

Must be run on Apple Silicon macOS (the same Mac where Gravity will be
installed). The official installer will ask for your administrator password
and shrink macOS to make room for Gravity. Back up your data first.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --mirror) [ $# -ge 2 ] || { echo "--mirror needs a value" >&2; exit 2; }; MIRROR=$2; shift 2 ;;
        --gui) MODE=gui; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

if [ "$(uname -s)" != "Darwin" ]; then
    echo "ERROR: Gravity Installer runs only on macOS (Apple Silicon)." >&2
    echo "On Linux use ./scripts/download.sh to fetch/verify the image." >&2
    exit 1
fi
if [ "$(uname -m)" != "arm64" ]; then
    echo "ERROR: Gravity Linux requires an Apple Silicon (arm64) Mac." >&2
    exit 1
fi
[ -d "/System" ] || { echo "ERROR: this does not look like a normal macOS system." >&2; exit 1; }

if [ ! -f "$MIRROR/os/$IMAGE" ] || [ ! -f "$MIRROR/installer/installer-0.1.8.tar.gz" ]; then
    echo "Local mirror is incomplete; downloading and verifying from GitHub..."
    "$REPO_DIR/scripts/download.sh" --mirror "$MIRROR"
fi

INSTALLER_DIR="$REPO_DIR/.work/installer"
APP="$INSTALLER_DIR/Gravity Installer.app"
if [ ! -x "$APP/Contents/MacOS/gravity-installer" ]; then
    rm -rf "$INSTALLER_DIR"
    mkdir -p "$INSTALLER_DIR"
    tar -xzf "$MIRROR/installer/installer-0.1.8.tar.gz" -C "$INSTALLER_DIR"
fi
[ -x "$APP/Contents/MacOS/gravity-installer" ] || {
    echo "ERROR: Gravity Installer.app was not found in the installer archive." >&2
    exit 1
}

# curl-downloaded files are not quarantined, but clear the flag just in case.
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

if [ "$MODE" = gui ]; then
    exec open -na "$APP" --args --no-auto-update \
        --catalog "$MIRROR/installer/installer_data.json" \
        --repository "$MIRROR"
fi

# exec </dev/tty ensures the TUI can read the terminal even if this script was
# itself launched from an unusual stdin.
if ( : </dev/tty ) 2>/dev/null; then
    exec </dev/tty >/dev/tty 2>/dev/tty
fi
exec "$APP/Contents/MacOS/gravity-installer" --tui --no-auto-update \
    --catalog "$MIRROR/installer/installer_data.json" \
    --repository "$MIRROR"
