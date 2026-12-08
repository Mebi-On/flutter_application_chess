#!/usr/bin/env bash
# Downloads the official Stockfish engine for Apple Silicon Macs into
# macos/stockfish/stockfish. The Xcode build ("Embed Stockfish" step) copies
# it into the app, which enables Play vs Computer on macOS.
#
# Stockfish is free software under the GNU GPL v3: https://stockfishchess.org
# The download is kept out of git (see .gitignore).
#
# Usage, from the project folder:   bash scripts/get_stockfish_macos.sh
set -euo pipefail

cd "$(dirname "$0")/.."
DEST_DIR="macos/stockfish"
DEST="$DEST_DIR/stockfish"

if [ "$(uname -s)" != "Darwin" ] || [ "$(uname -m)" != "arm64" ]; then
  echo "This script downloads the Apple Silicon (arm64) macOS build," >&2
  echo "but this machine is $(uname -s) $(uname -m)." >&2
  exit 1
fi

echo "Finding the latest Stockfish release..."
API="https://api.github.com/repos/official-stockfish/Stockfish/releases/latest"
URL=$(curl -fsSL "$API" 2>/dev/null \
  | grep -o '"browser_download_url": *"[^"]*macos-m1-apple-silicon[^"]*"' \
  | head -n 1 \
  | sed 's/.*"\(https[^"]*\)"$/\1/' || true)
if [ -z "$URL" ]; then
  URL="https://github.com/official-stockfish/Stockfish/releases/latest/download/stockfish-macos-m1-apple-silicon.tar"
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "Downloading $URL"
curl -fL --progress-bar -o "$TMP/download" "$URL"

case "$URL" in
  *.tar) tar -xf "$TMP/download" -C "$TMP" ;;
  *.zip) unzip -q "$TMP/download" -d "$TMP" ;;
  *) cp "$TMP/download" "$TMP/stockfish-macos-download" ;;
esac

BIN=$(find "$TMP" -type f -name 'stockfish-macos*' ! -name '*.tar' ! -name '*.zip' | head -n 1)
if [ -z "$BIN" ]; then
  echo "Couldn't find the Stockfish program in the download." >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
cp "$BIN" "$DEST"
chmod +x "$DEST"
xattr -d com.apple.quarantine "$DEST" 2>/dev/null || true

echo "Checking the engine starts..."
OUTPUT=$(printf 'uci\nquit\n' | "$DEST" 2>&1 || true)
if printf '%s' "$OUTPUT" | grep -q uciok; then
  echo "Stockfish is ready at $DEST"
  echo "Now rebuild the app:  flutter run -d macos"
else
  echo "Downloaded, but the engine didn't answer a test command:" >&2
  printf '%s\n' "$OUTPUT" | head -n 5 >&2
  exit 1
fi
