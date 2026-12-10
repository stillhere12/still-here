#!/bin/bash
# Builds "build/still here.app" (release, with the app icon), signed with a
# local signing identity so the Accessibility permission survives rebuilds
# (see scripts/signing.sh; falls back to ad hoc signing with a warning).
# --install: quits the running copy (and the old Rust "teamsie"), replaces
# /Applications/still here.app and opens it. If the new build's designated
# requirement differs from the installed one's, macOS's old Accessibility
# entry no longer matches the app, so it is cleared and macOS asks once more.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="0.5.0"
BUNDLE_ID="local.stillhere"
OUT="$HOME/.cache/stillhere-build/release"
INSTALLED="/Applications/still here.app"
# Where 0.4 and earlier went; removed on install so only one copy is left.
OLD_INSTALL="$HOME/Applications/still here.app"
# shellcheck source=signing.sh
. "$SRC/scripts/signing.sh"

SWIFT_CMD=build "$SRC/scripts/test.sh" -c release
APP="$SRC/build/still here.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$OUT/StillHere" "$APP/Contents/MacOS/StillHere"
sed "s/__VERSION__/$VERSION/g" "$SRC/packaging/Info.plist" > "$APP/Contents/Info.plist"

# Archivo and Courier Prime (SIL Open Font License, licences alongside);
# Typeface.registerBundledFonts() loads them from here at launch.
if [[ -d "$SRC/packaging/Fonts" ]]; then
  mkdir -p "$APP/Contents/Resources/Fonts"
  cp "$SRC/packaging/Fonts/"*.ttf "$SRC/packaging/Fonts/"*.txt "$APP/Contents/Resources/Fonts/"
fi

ICONS="$(mktemp -d)"
"$OUT/stillhere-check" make-icon "$ICONS" >/dev/null
iconutil -c icns "$ICONS/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONS"

sign_app "$APP" "$BUNDLE_ID"
NEW_DR="$(designated_requirement "$APP")"
echo "built $APP ($VERSION)"
echo "designated requirement: ${NEW_DR:-none}"

if [[ "${1:-}" == "--install" ]]; then
  OLD_DR=""
  if [[ -d "$INSTALLED" ]]; then
    OLD_DR="$(designated_requirement "$INSTALLED")"
  fi
  pkill -x StillHere 2>/dev/null || true
  pkill -x teamsie 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/local.teamsie.plist"
  if [[ -d "$OLD_INSTALL" && -z "$OLD_DR" ]]; then
    OLD_DR="$(designated_requirement "$OLD_INSTALL")"
  fi
  rm -rf "$OLD_INSTALL"
  rm -rf "$INSTALLED"
  cp -R "$APP" /Applications/
  echo "installed /Applications/still here.app"
  # macOS checks the app against the requirement stored with its
  # Accessibility entry. With a new requirement the old entry shows "on" in
  # System Settings and does nothing, so it goes, and the app asks again.
  if [[ -n "$OLD_DR" && "$OLD_DR" != "$NEW_DR" ]]; then
    # tccutil finds the app by its bundle id through Launch Services.
    LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    if [[ -x "$LSREGISTER" ]]; then
      "$LSREGISTER" -f "$INSTALLED" >/dev/null 2>&1 || true
    fi
    if ! tccutil reset Accessibility "$BUNDLE_ID" >/dev/null 2>&1; then
      echo "note: tccutil couldn't clear the old Accessibility entry;"
      echo "      Allow Accessibility Access… in Still Here's menu clears it too."
    fi
    # Event posting has its own entry in the same list; usually none.
    tccutil reset PostEvent "$BUNDLE_ID" >/dev/null 2>&1 || true
    echo
    if [[ "$SIGNED_WITH" == identity ]]; then
      echo "Still Here is now signed with \"$SIGN_NAME\", so macOS will ask for"
      echo "Accessibility access one more time. Allow it once; later rebuilds keep it."
    else
      echo "Still Here is signed ad hoc, so macOS will ask for Accessibility access"
      echo "again now, and after every rebuild until local signing works."
    fi
    echo
  fi
  open "$INSTALLED"
fi
