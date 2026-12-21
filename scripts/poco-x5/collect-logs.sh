#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# collect-logs.sh [NAME]: copies the app's logs and the phone's state into
# work/poco-x5/logs-<date>[-NAME]/ (git-ignored: ikernel.log names networks and apps).
# Then:  python3 -I scripts/poco-x5/gpu_floor.py
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/env.sh"
ROOT=$(cd "$HERE/../.." && pwd)
OUT="$ROOT/work/poco-x5/logs-$(date +%Y-%m-%dT%H%M)${1:+-$1}"
mkdir -p "$OUT"
for f in gpu-probe.log gpu-host.log ikernel.log ikernel.previous.log fwprep.log display-mode; do
  adb exec-out run-as dev.idroid.panel cat "files/$f" > "$OUT/$f" 2>/dev/null || rm -f "$OUT/$f"
done
grep -m1 versionName <<<"$(adb shell dumpsys package dev.idroid.panel)" | tr -d ' ' > "$OUT/app-version.txt"
bash "$HERE/device-info.sh" > "$OUT/device.md"
adb logcat -d -b main,crash -t 3000 > "$OUT/logcat.txt" 2>/dev/null || true
echo "$OUT"
ls -la "$OUT"
