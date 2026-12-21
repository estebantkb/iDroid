#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# check-toolchain.sh: what this machine has, and lacks, to build iDroid (docs/building.md).
# Exit status 1 when something required is missing.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/env.sh"
miss=0
ok()   { printf '  \033[32mok\033[0m   %-14s %s\n' "$1" "$2"; }
bad()  { printf '  \033[31mfalta\033[0m %-14s %s\n' "$1" "$2"; miss=1; }
warn() { printf '  \033[33maviso\033[0m %-14s %s\n' "$1" "$2"; }
need() { if command -v "$1" >/dev/null; then ok "$1" "$($2 2>&1 | head -1)"; else bad "$1" "$3"; fi; }

echo "Herramientas de compilación:"
need go     "go version"          "Go $(awk '/^go /{print $2}' "$HERE/../../tools/fwprep/go.mod") (setup-toolchain.sh)"
need cmake  "cmake --version"     "dnf install cmake (o setup-toolchain.sh)"
need ninja  "ninja --version"     "dnf install ninja-build (o setup-toolchain.sh)"
need cc     "cc --version"        "dnf install gcc"
need patch  "patch --version"     "dnf install patch"
need java   "java -version"       "un JDK"
need python3 "python3 --version"  "python3"
need uv     "uv --version"        "setup-toolchain.sh"
need adb    "adb version"         "Android platform-tools"
need rustup "rustup --version"    "https://rustup.rs (solo GPU)"
if [ -e /usr/include/zlib.h ]; then ok zlib-devel /usr/include/zlib.h; else bad zlib-devel "dnf install zlib-devel"; fi

echo "Android:"
if [ -d "$ANDROID_HOME" ]; then ok ANDROID_HOME "$ANDROID_HOME"; else bad ANDROID_HOME "no existe"; fi
case "$(basename "${ANDROID_NDK:-none}")" in
  29.*) ok ANDROID_NDK "$ANDROID_NDK" ;;
  none) bad ANDROID_NDK "instala NDK 29 (setup-toolchain.sh)" ;;
  *)    warn ANDROID_NDK "$ANDROID_NDK (el proyecto pide NDK 29)" ;;
esac
if ls -d "$ANDROID_HOME"/platforms/android-37* >/dev/null 2>&1; then ok platform-37 found; else bad platform-37 "sdkmanager 'platforms;android-37'"; fi
if command -v rustup >/dev/null; then
  if rustup target list --installed 2>/dev/null | grep -q aarch64-linux-android; then ok rust-target aarch64-linux-android
  else warn rust-target "rustup target add aarch64-linux-android (solo GPU)"; fi
fi

echo "Teléfono:"
if [ -n "$ANDROID_SERIAL" ] && adb -s "$ANDROID_SERIAL" get-state >/dev/null 2>&1; then
  ok adb "$ANDROID_SERIAL ($(adb -s "$ANDROID_SERIAL" shell getprop ro.product.device | tr -d '\r'))"
else warn adb "ningún teléfono conectado"; fi

echo "Limitación conocida: las piezas de guest/ y el bundle Metal necesitan macOS + Xcode."
exit $miss
