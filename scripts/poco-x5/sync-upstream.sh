#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# sync-upstream.sh [--push]: brings tiann/iDroid's main into ours.
#   main     fast-forwards to upstream/main (main is a clean mirror: never commit on it)
#   poco-x5  merges main; a conflict stops here for a person to resolve
# --push sends both branches to origin (the fork) afterwards.
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Hay cambios sin commit: guárdalos primero." >&2; exit 1; }
start=$(git branch --show-current)
git fetch upstream
git switch -q main && git merge --ff-only upstream/main
git switch -q poco-x5 && git merge --no-edit -s ort main
git log --oneline -1
[ "${1:-}" = --push ] && git push origin main poco-x5
git switch -q "$start"
