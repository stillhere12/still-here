#!/bin/bash
# Development helper. Rebuilds on request, so the app can be built and
# checked from a session that only sees this folder. Start it in Terminal
# and leave it running; stop it with Ctrl-C.
#
#   request: a file _build/request-<id> holding all, build, shots, test or install
#   result:  _build/<id>.log, _build/<id>.status (running, ok or fail),
#            _build/<id>-shots/ (Settings and menu bar panel screenshots, icon)
set -uo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$SRC/_build"
BIN="$HOME/.cache/stillhere-build/debug"
mkdir -p "$OUT"
{ sw_vers; swift --version; } > "$OUT/env.txt" 2>&1
echo "still here dev watcher: waiting for requests in $OUT (Ctrl-C to stop)"

# step <name> <seconds> <command...>: runs with a time limit and logs the result.
step() {
  local name="$1" t="$2"
  shift 2
  echo "== ${name} ($(date '+%H:%M:%S'))"
  if perl -e 'alarm shift; exec { $ARGV[0] } @ARGV or die "cannot run $ARGV[0]: $!\n"' "$t" "$@"; then
    echo "== ${name}: ok"
  else
    echo "== ${name}: FAILED"
    return 1
  fi
}

process() {
  local f="$1" id mode ok=1
  id="$(basename "$f")"
  id="${id#request-}"
  mode="$(tr -d '[:space:]' < "$f")"
  rm -f "$f"
  echo running > "$OUT/$id.status"
  echo "$(date '+%H:%M:%S') ${id}: ${mode} ..."
  {
    case "$mode" in
      test)
        step tests 1200 "$SRC/scripts/test.sh" || ok=0 ;;
      install)
        step install 1200 "$SRC/scripts/bundle.sh" --install || ok=0 ;;
      build|shots|all)
        step build 1200 env SWIFT_CMD=build "$SRC/scripts/test.sh" || ok=0
        if [ "$ok" = 1 ] && [ "$mode" != build ]; then
          rm -rf "$OUT/$id-shots"
          mkdir -p "$OUT/$id-shots"
          step self-check 120 "$BIN/StillHere" --self-check "$OUT/$id-shots" || ok=0
          step icon 60 "$BIN/stillhere-check" preview "$OUT/$id-shots/icon" || ok=0
        fi
        if [ "$ok" = 1 ] && [ "$mode" = all ]; then
          step tests 1200 "$SRC/scripts/test.sh" || ok=0
        fi ;;
      *)
        echo "unknown request: ${mode}"
        ok=0 ;;
    esac
  } > "$OUT/$id.log" 2>&1
  if [ "$ok" = 1 ]; then echo ok > "$OUT/$id.status"; else echo fail > "$OUT/$id.status"; fi
  echo "$(date '+%H:%M:%S') ${id}: $(cat "${OUT}/${id}.status")"
}

while true; do
  for f in "$OUT"/request-*; do
    [ -e "$f" ] && process "$f"
  done
  sleep 2
done
