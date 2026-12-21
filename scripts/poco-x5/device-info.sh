#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# device-info.sh: the phone's facts that decide what iDroid can do on it, as Markdown.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/env.sh"
p() { adb shell getprop "$1" | tr -d '\r'; }
echo "# $(p ro.product.marketname) ($(p ro.product.model), $(p ro.product.device)) — $(date +%F)"
echo
echo "- SoC: $(p ro.soc.model)"
echo "- Android $(p ro.build.version.release) (SDK $(p ro.build.version.sdk)), $(p ro.mi.os.version.name) $(p ro.build.version.incremental)"
echo "- Kernel: $(adb shell uname -r | tr -d '\r')"
echo "- CPU features: $(adb shell grep -m1 Features /proc/cpuinfo | cut -d: -f2- | tr -d '\r')"
echo "- CPU clusters (cpufreq policies):"
# shellcheck disable=SC2016  # expanded by the phone's shell, not here
adb shell 'for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "  - $(basename $p): cpus $(cat $p/related_cpus), max $(($(cat $p/cpuinfo_max_freq)/1000)) MHz"; done' | tr -d '\r'
echo "- Memory: $(adb shell grep MemTotal /proc/meminfo | awk '{printf "%.1f GB", $2/1048576}')"
echo "- Free on /data: $(adb shell df -h /data | tail -1 | awk '{print $4}')"
echo "- GPU: $(adb shell dumpsys SurfaceFlinger | grep -m1 'GLES:' | sed 's/.*GLES: //' | tr -d '\r')"
echo "- Display: $(adb shell wm size | tail -1 | sed 's/.*: //' | tr -d '\r'), modes $(adb shell dumpsys display | grep -oE 'fps=[0-9]+' | cut -d= -f2 | sort -nu | paste -sd/) Hz"
echo "- iDroid: $(adb shell dumpsys package dev.idroid.panel | grep -m1 versionName | tr -d ' \r')"
