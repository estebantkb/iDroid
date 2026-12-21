#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# setup-toolchain.sh: installs, without root, what check-toolchain.sh reports missing and can be
# installed per user: Go (pinned by tools/fwprep/go.mod) under ~/.local/opt/go, uv/cmake/ninja
# with pip --user, Android NDK 29 with sdkmanager, the Rust Android target. Prints the dnf
# command for the system packages that need root (gcc, patch, zlib-devel).
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/env.sh"
GOV=$(awk '/^go /{print $2}' "$HERE/../../tools/fwprep/go.mod")

if ! command -v go >/dev/null || [ "$(go env GOVERSION)" \< "go$GOV" ]; then
  echo "== Go $GOV (o el último parche de esa versión)"
  REL=$(curl -fsSL 'https://go.dev/dl/?mode=json' | python3 -I -c "
import json,sys; v='go$GOV'.rsplit('.',1)[0]
print(next(r['version'] for r in json.load(sys.stdin) if r['version'].startswith(v)))")
  T=$(mktemp -d)
  curl -fsSL -o "$T/go.tgz" "https://go.dev/dl/$REL.linux-amd64.tar.gz"
  rm -rf "$HOME/.local/opt/go" && mkdir -p "$HOME/.local/opt" && tar -C "$HOME/.local/opt" -xzf "$T/go.tgz"
  rm -rf "$T"
fi

for t in uv cmake ninja; do
  command -v "$t" >/dev/null || { echo "== $t (pip --user)"; python3 -m pip install --user --quiet "$t"; }
done

SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
[ -x "$SDKM" ] || SDKM=$(find "$ANDROID_HOME"/cmdline-tools -path "*/bin/sdkmanager" 2>/dev/null | head -1)
if ! ls -d "$ANDROID_HOME"/ndk/29.* >/dev/null 2>&1; then
  NDK=$("$SDKM" --list 2>/dev/null | grep -oE 'ndk;29\.[0-9.]+' | sort -V | tail -1)
  echo "== $NDK"
  "$SDKM" --install "$NDK" < <(yes) >/dev/null
fi

command -v rustup >/dev/null && rustup target add aarch64-linux-android >/dev/null

MISSING=()
command -v cc >/dev/null || MISSING+=(gcc)
command -v patch >/dev/null || MISSING+=(patch)
[ -e /usr/include/zlib.h ] || MISSING+=(zlib-devel)
if [ ${#MISSING[@]} -gt 0 ]; then
  echo
  echo "Falta lo que necesita root; ejecútalo tú:  sudo dnf install ${MISSING[*]}"
fi
echo
bash "$HERE/check-toolchain.sh" || true
