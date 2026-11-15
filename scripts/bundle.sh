#!/bin/bash
# Builds "build/still here.app" (release, ad-hoc signed, with the app icon).
# --install: quits the running copy (and the old Rust "teamsie"), replaces
# ~/Applications/still here.app and opens it.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="0.3.0"
OUT="$HOME/.cache/stillhere-build/release"

SWIFT_CMD=build "$SRC/scripts/test.sh" -c release
APP="$SRC/build/still here.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$OUT/StillHere" "$APP/Contents/MacOS/StillHere"
sed "s/__VERSION__/$VERSION/g" "$SRC/packaging/Info.plist" > "$APP/Contents/Info.plist"

ICONS="$(mktemp -d)"
"$OUT/stillhere-check" make-icon "$ICONS" >/dev/null
iconutil -c icns "$ICONS/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONS"

codesign --force --sign - "$APP"
echo "built $APP ($VERSION)"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x StillHere 2>/dev/null || true
  pkill -x teamsie 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/local.teamsie.plist"
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/still here.app"
  cp -R "$APP" "$HOME/Applications/"
  echo "installed ~/Applications/still here.app"
  open "$HOME/Applications/still here.app"
fi
