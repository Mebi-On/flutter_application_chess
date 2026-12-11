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

# The macOS build that runs on Apple Silicon. The file name has changed
# between releases: older ones have "m1-apple-silicon", newer ones a single
# "universal" build for every Mac.
MAC_ASSETS=$(printf '%s\n' "$ASSETS" | grep -i 'macos' || true)
URL=$(printf '%s\n' "$MAC_ASSETS" \
  | grep -iE 'apple-silicon|m1|arm64|aarch64' | head -n 1 || true)
if [ -z "$URL" ]; then
  URL=$(printf '%s\n' "$MAC_ASSETS" | grep -i 'universal' | head -n 1 || true)
fi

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

# Find the Mach-O programs in the download, most likely first: ones named
# like the engine, then the biggest. Each is tested on its own (the app runs
# it on its own too) and the first that answers is kept.
LIST="$TMP/candidates.txt"
: > "$LIST"
find "$TMP/x" -type f > "$TMP/files.txt"
while IFS= read -r f; do
  if file "$f" 2>/dev/null | grep 'Mach-O' >/dev/null; then
    NAME=$(basename "$f")
    PRIORITY=1
    if [ "$NAME" = "stockfish" ] || [ "${NAME#stockfish-macos}" != "$NAME" ]; then
      PRIORITY=0
    fi
    SIZE=$(stat -f%z "$f")
    printf '%s %s %s\n' "$PRIORITY" "$SIZE" "$f" >> "$LIST"
  fi
done < "$TMP/files.txt"
# Sort by priority, then biggest first; keep just the path (it may contain spaces)
CANDIDATES=$(sort -k1,1n -k2,2nr "$LIST" | cut -d' ' -f3-)
if [ -z "$CANDIDATES" ]; then
  echo "Couldn't find a Mac program in the download." >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
echo "Checking the engine starts..."
LAST_OUTPUT=""
while IFS= read -r BIN; do
  cp "$BIN" "$DEST"
  chmod +x "$DEST"
  xattr -d com.apple.quarantine "$DEST" 2>/dev/null || true
  OUTPUT=$(printf 'uci\nquit\n' | "$DEST" 2>&1 || true)
  if printf '%s' "$OUTPUT" | grep uciok >/dev/null; then
    echo "Stockfish is ready at $DEST (from $(basename "$BIN"))"
    echo "Now rebuild the app:  flutter run -d macos"
    exit 0
  fi
  LAST_OUTPUT=$OUTPUT
done <<< "$CANDIDATES"

rm -f "$DEST"
echo "Downloaded, but none of the programs answered a test command." >&2
echo "Files in the download:" >&2
find "$TMP/x" -type f | sed "s|$TMP/x/|  |" >&2
printf 'Last output:\n%s\n' "$LAST_OUTPUT" | head -n 6 >&2
exit 1
