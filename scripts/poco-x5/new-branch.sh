#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# new-branch.sh TYPE [NNN] SLUG: starts a work branch from the latest origin/dev.
#   TYPE  feature | fix | perf | docs | chore | ci | hotfix (hotfix starts from origin/main)
#   NNN   the spec's number, for feature/fix/perf (docs/poco-x5/specs/NNN-*.md)
#   SLUG  a few words in kebab-case
# Example: scripts/poco-x5/new-branch.sh perf 003 frame-threads-a78  →  perf/003-frame-threads-a78
set -euo pipefail
cd "$(dirname "$0")/../.."
usage() { sed -n '3,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
[ $# -ge 2 ] || usage
type=$1; shift
case $type in
  feature|fix|perf) if [ $# -ne 2 ] || ! [[ $1 =~ ^[0-9]{3}$ ]]; then
                      echo "$type necesita número de spec (NNN) y slug" >&2; usage
                    fi
                    name="$type/$1-$2"
                    ls docs/poco-x5/specs/"$1"-*.md >/dev/null 2>&1 || echo "aviso: no hay spec docs/poco-x5/specs/$1-*.md: créala desde 000-plantilla.md" >&2 ;;
  docs|chore|ci|hotfix) [ $# -eq 1 ] || usage; name="$type/$1" ;;
  *) usage ;;
esac
[[ ${name#*/} =~ ^[a-z0-9][a-z0-9.-]*$ ]] || { echo "slug en minúsculas y con guiones: $name" >&2; exit 2; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "Hay cambios sin commit: guárdalos primero." >&2; exit 1; }
base=origin/dev; [ "$type" = hotfix ] && base=origin/main
git fetch -q origin
git switch --no-track -c "$name" "$base"
echo "Rama $name creada desde $base. Al terminar: git push -u origin $name && gh pr create --base ${base#origin/} --template poco-x5.md"
