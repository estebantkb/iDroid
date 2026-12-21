#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# sync-upstream.sh [--push]: brings tiann/iDroid's main into our dev through a pull request
# (docs/poco-x5/RAMAS.md). Upstream's history is merged, never squashed or rebased, so the
# next sync only adds what is new.
#   1. a branch chore/sync-upstream-YYYYMMDD from origin/dev
#   2. git merge --signoff upstream/main (a conflict stops here for a person to resolve,
#      then: git add ... && git commit -s, and run this script's --push step by hand)
#   3. with --push: pushes the branch and opens the pull request into dev (merge, not squash)
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Hay cambios sin commit: guárdalos primero." >&2; exit 1; }
git fetch -q upstream
git fetch -q origin
new=$(git rev-list --count origin/dev..upstream/main)
if [ "$new" = 0 ]; then echo "dev ya tiene todo upstream/main."; exit 0; fi
b="chore/sync-upstream-$(date +%Y%m%d)"
git switch --no-track -c "$b" origin/dev
git merge --signoff --no-edit -m "chore: merge upstream tiann/iDroid main ($(git rev-parse --short upstream/main))" upstream/main
echo "$new commits de upstream fusionados en $b."
if [ "${1:-}" = --push ]; then
  git push -u origin "$b"
  gh pr create --base dev --head "$b" --label upstream \
    --title "chore: sync with upstream ($(date +%F))" \
    --body "Fusiona $new commits de tiann/iDroid main ($(git rev-parse --short upstream/main)). Hacer merge con **merge commit**, no squash."
else
  echo "Siguiente: git push -u origin $b && gh pr create --base dev  (o vuelve a ejecutar con --push)"
fi
