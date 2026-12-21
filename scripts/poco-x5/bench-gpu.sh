#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# bench-gpu.sh LABEL [GPU-HOST-ARG...]: measures one GPU host configuration on the phone.
#   1. writes the arguments to the app's files/gpu-host.args (one a line; they come after the
#      app's own, so `--env TU_DEBUG=...` overrides the Turnip mode of Settings); none: removed
#   2. restarts iOS cleanly (force-stop shuts it down; data stays) and opens the app
#   3. waits for the first frames, then QUIET seconds (default 150) for the boot's work to end
#   4. records idle CPU (gpu/perf/cpu.sh), two Home Screen drags (gpu/perf/app-drag.sh) and the
#      next "passes over 60.0 s" line of reims-vgpu (GPU time, render passes and restarts)
#   5. removes files/gpu-host.args (and files/ikernel.args, if it wrote one) unless KEEP=1
# IKERNEL_ARGS="--log frames": ikernel options for this boot, written one a word to
# files/ikernel.args (only where the app has none of its own there).
# The report goes to work/poco-x5/bench/<date>-LABEL.txt (git-ignored) and to stdout; beside it,
# LABEL.drag1/.drag2 (the drags' whole output), LABEL.png and LABEL.after.png (the screen as the
# drags start and end: check that it is the first Home Screen page, not an app; the report says
# whether they match, by same_screen.py) and LABEL.gpu-host.log (the boot's host log).
# Start with iDroid in front on the first Home Screen page, portrait, the phone cool.
# Examples: scripts/poco-x5/bench-gpu.sh sysmem --env TU_DEBUG=sysmem,noubwc
#           IKERNEL_ARGS="--log frames" scripts/poco-x5/bench-gpu.sh diag -v
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
. "$HERE/env.sh"
[ $# -ge 1 ] || { sed -n '3,20p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
label=$1; shift
PKG=dev.idroid.panel
QUIET=${QUIET:-150}
OUT="$ROOT/work/poco-x5/bench"
mkdir -p "$OUT"
REPORT="$OUT/$(date +%Y-%m-%dT%H%M)-$label.txt"
BASE=${REPORT%.txt}
rs() { adb shell run-as "$PKG" "$@"; }
wrote_kernel_args=0
if [ -n "${IKERNEL_ARGS:-}" ]; then
  if rs test -e files/ikernel.args; then
    echo "files/ikernel.args exists already: leaving it, and IKERNEL_ARGS unused" >&2
  else
    # shellcheck disable=SC2086  # one argument a word, on purpose
    printf '%s\n' $IKERNEL_ARGS | adb shell "run-as $PKG sh -c 'cat > files/ikernel.args'"
    wrote_kernel_args=1
  fi
fi

{
  echo "# $label: gpu-host.args = ${*:-(none)}; ikernel.args = $([ $wrote_kernel_args = 1 ] && echo "$IKERNEL_ARGS" || echo '(none)')"
  echo "# $(grep -m1 versionName <<<"$(adb shell dumpsys package "$PKG")" | tr -d ' \r')"
  if [ $# -gt 0 ]; then
    printf '%s\n' "$@" | adb shell "run-as $PKG sh -c 'cat > files/gpu-host.args'"
  else
    rs rm -f files/gpu-host.args
  fi
  adb shell am force-stop "$PKG"
  sleep 3
  adb shell am start -n "$PKG/.MainActivity" >/dev/null
  start=$(date +%s)
  for _ in $(seq 1 60); do
    sleep 3
    n=$(adb exec-out run-as "$PKG" cat files/gpu-host.log 2>/dev/null | grep -ac 'frames to the app' || true)
    [ "${n:-0}" -ge 3 ] && break
  done
  echo "# first frames after $(( $(date +%s) - start )) s"
  adb logcat -d | grep -E " iDroid +:.*GPU's host is up" | tail -1 | sed 's/^.*iDroid *: /# /'
  sleep "$QUIET"
  echo "## idle CPU"
  bash "$ROOT/gpu/perf/cpu.sh" 15 2>&1 | tail -11
  echo "## drags"
  # What iOS shows when the drags start: they mean something only on the first Home Screen page.
  adb exec-out screencap -p > "$BASE.png" && echo "# the screen before the drags: $BASE.png"
  for run in 1 2; do
    echo "# drag $run"
    bash "$ROOT/gpu/perf/app-drag.sh" home > "$BASE.drag$run" 2>&1 || true
    tail -6 "$BASE.drag$run"
    sleep 3
  done
  # A missed drag leaves iOS a page off (Today View on a one-page Home Screen): the numbers are
  # then another screen's. The drags go and come back, so a good run ends where it began.
  sleep 2
  adb exec-out screencap -p > "$BASE.after.png"
  if python3 -I "$HERE/same_screen.py" "$BASE.png" "$BASE.after.png"; then
    echo "# drags: VALID (iOS ended on the page it began on)"
  else
    echo "# drags: NOT VALID (iOS ended on another page: see $BASE.after.png)"
  fi
  echo "## GPU over the next full minute of reims-vgpu"
  before=$(adb exec-out run-as "$PKG" cat files/gpu-host.log | grep -ac 'passes over 60.0 s' || true)
  for _ in $(seq 1 40); do
    sleep 3
    now=$(adb exec-out run-as "$PKG" cat files/gpu-host.log | grep -ac 'passes over 60.0 s' || true)
    [ "${now:-0}" -gt "${before:-0}" ] && break
  done
  adb exec-out run-as "$PKG" cat files/gpu-host.log | grep -a 'passes over 60.0 s' | tail -1
  echo "## the phone"
  grep -m1 temperature <<<"$(adb shell dumpsys battery)" | tr -d '\r'
  adb exec-out run-as "$PKG" cat files/gpu-host.log > "$BASE.gpu-host.log" || true
  if [ "${KEEP:-0}" != 1 ]; then
    rs rm -f files/gpu-host.args
    [ $wrote_kernel_args = 1 ] && rs rm -f files/ikernel.args
    echo "# args files removed"
  fi
} 2>&1 | tee "$REPORT"
echo "Report: $REPORT"
