# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck shell=bash
# Source it:  . scripts/poco-x5/env.sh
# Environment for building iDroid on this Linux machine and working against the Poco X5 5G
# (codename moonstone). Every variable can be set beforehand to override it.

# The phone: the first adb device whose codename is moonstone, else whatever adb sees first.
if [ -z "${ANDROID_SERIAL:-}" ] && command -v adb >/dev/null; then
  ANDROID_SERIAL=$(adb devices -l 2>/dev/null | awk '/ device / && /device:moonstone/ {print $1; exit}')
  [ -n "$ANDROID_SERIAL" ] || ANDROID_SERIAL=$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1; exit}')
fi
export ANDROID_SERIAL

# Where iOS lives: the installed app's data directory (run-as works with the release APK).
export IDROID_TARGET="${IDROID_TARGET:-app}"

# Android SDK / NDK. The project asks for NDK 29 (docs/building.md); prefer it when present.
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
if [ -z "${ANDROID_NDK:-}" ]; then
  for n in "$ANDROID_HOME"/ndk/29.* "$ANDROID_HOME"/ndk/*; do
    [ -d "$n" ] && { ANDROID_NDK=$n; break; }
  done
fi
export ANDROID_NDK

# Tools installed without root by setup-toolchain.sh.
for d in "$HOME/.local/opt/go/bin" "$HOME/go/bin" "$HOME/.local/bin" "$HOME/.cargo/bin" \
         "$ANDROID_HOME/platform-tools" "$ANDROID_HOME/cmdline-tools/latest/bin"; do
  case ":$PATH:" in *":$d:"*) ;; *) [ -d "$d" ] && PATH="$d:$PATH" ;; esac
done
export PATH
