#!/usr/bin/env bash
# Universal Linux installer for Ludo 3D:
#   curl -fsSL https://raw.githubusercontent.com/peter14l/ludo-3d/main/packaging/install.sh | bash
set -euo pipefail

REPO="peter14l/ludo-3d"
DEST="${HOME}/.local/bin"
mkdir -p "$DEST"

URL="$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
  | grep -oE 'https://[^"]+/ludo-linux-x86_64\.tar\.gz' | head -n 1)"

if [ -z "$URL" ]; then
  echo "Could not find ludo-linux-x86_64.tar.gz in latest release of ${REPO}." >&2
  exit 1
fi

echo "Downloading ${URL}..."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL "$URL" | tar -xz -C "$TMP"
install -m 755 "$TMP/ludo" "$DEST/ludo-3d"
echo "Installed Ludo 3D to ${DEST}/ludo-3d"
echo "Run with: ludo-3d"
