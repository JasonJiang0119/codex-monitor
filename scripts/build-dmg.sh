#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/Codex Monitor.app"
STAGE="$ROOT/.build/dmg-root"
DMG="$ROOT/dist/Codex-Monitor-0.2.0.dmg"

"$ROOT/scripts/build-app.sh"

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/Codex Monitor.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create \
  -volname "Codex Monitor" \
  -srcfolder "$STAGE" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -ov \
  "$DMG"

hdiutil verify "$DMG"

VERIFY_MOUNT="/tmp/codex-monitor-dmg-verify-$$"
mkdir -p "$VERIFY_MOUNT"
hdiutil attach -readonly -nobrowse -mountpoint "$VERIFY_MOUNT" "$DMG" >/dev/null
trap 'hdiutil detach "$VERIFY_MOUNT" >/dev/null 2>&1 || true; rmdir "$VERIFY_MOUNT" >/dev/null 2>&1 || true' EXIT
codesign --verify --deep --strict "$VERIFY_MOUNT/Codex Monitor.app"
test -L "$VERIFY_MOUNT/Applications"
hdiutil detach "$VERIFY_MOUNT" >/dev/null
rmdir "$VERIFY_MOUNT"
trap - EXIT

echo "$DMG"
