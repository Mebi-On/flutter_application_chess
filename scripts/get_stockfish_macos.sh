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
RELEASE_JSON=$(curl -fsSL "$API" 2>&1) || {
  echo "Couldn't reach GitHub to find the latest release:" >&2
  echo "$RELEASE_JSON" | head -n 3 >&2
  exit 1
}

# All download links in the release
ASSETS=$(printf '%s' "$RELEASE_JSON" \
  | grep -o '"browser_download_url": *"[^"]*"' \
  | sed 's/.*"\(https[^"]*\)"$/\1/' || true)

# The macOS Apple Silicon build (the file name has changed between releases)
URL=$(printf '%s\n' "$ASSETS" | grep -i 'macos' \
  | grep -iE 'apple-silicon|m1|arm64|aarch64' | head -n 1 || true)

if [ -z "$URL" ]; then
  echo "Couldn't find an Apple Silicon macOS build in the latest release." >&2
  echo "These files were available:" >&2
  printf '%s\n' "$ASSETS" | sed 's/^/  /' >&2
  exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "Downloading $URL"
curl -fL --progress-bar -o "$TMP/download" "$URL"

mkdir -p "$TMP/x"
case "$URL" in
  *.tar|*.tar.gz|*.tgz) tar -xf "$TMP/download" -C "$TMP/x" ;;
  *.zip) unzip -q "$TMP/download" -d "$TMP/x" ;;
  *) cp "$TMP/download" "$TMP/x/stockfish" ;;
esac

# The engine is the largest Mach-O program in the download
BIN=""
BIGGEST=0
while IFS= read -r f; do
  if file "$f" | grep -q 'Mach-O'; then
    SIZE=$(stat -f%z "$f")
    if [ "$SIZE" -gt "$BIGGEST" ]; then BIGGEST=$SIZE; BIN=$f; fi
  fi
done < <(find "$TMP/x" -type f)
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
