#!/bin/bash
# Runs `swift test` (or SWIFT_CMD=build ...). Sources are mirrored to a
# folder without spaces (the project path has one) and built there.
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$HOME/.cache/stillhere-src"
[[ -L "$WORK" ]] && rm "$WORK"
mkdir -p "$WORK"
rsync -a --delete "$SRC/Package.swift" "$SRC/Sources" "$SRC/Tests" "$WORK/"
cd "$WORK"
# The Swift Testing macro plugin lives in a subfolder that the build system
# sometimes fails to pass to the compiler; add it explicitly.
PLUGINS="$(dirname "$(xcrun --find swift)")/../lib/swift/host/plugins/testing"
exec swift "${SWIFT_CMD:-test}" --scratch-path "$HOME/.cache/stillhere-build" \
  -Xswiftc -plugin-path -Xswiftc "$PLUGINS" "$@"
