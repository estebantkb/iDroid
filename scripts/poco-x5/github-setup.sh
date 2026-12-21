#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# github-setup.sh [OWNER/REPO]: sets the fork's GitHub up for the branch flow of
# docs/poco-x5/RAMAS.md. Safe to run again: every step leaves things as they should be.
#   - disables upstream's workflows in the fork (Mac runner, OpenAI keys, upstream's site),
#     keeping their files so merges from upstream stay clean
#   - merge settings: squash (features → dev) and merge commits (promotions, upstream syncs),
#     no rebase merges, head branches deleted after merging, auto-merge allowed
#   - dev as the default branch (pull requests target it unless told otherwise)
#   - labels for the areas and for specs
#   - rulesets: dev, test and main take changes only through pull requests whose checks pass,
#     and cannot be force-pushed or deleted
# Needs: gh logged in with admin rights on the repository; dev, test and main pushed.
set -euo pipefail
REPO=${1:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}
echo "== $REPO"

for b in dev test main; do
  gh api "repos/$REPO/branches/$b" --silent || { echo "falta la rama $b en GitHub: haz push primero" >&2; exit 1; }
done

echo "== workflows de upstream: desactivados"
for wf in apk.yml cache-prune.yml docker.yml gpu-patches.yml issues.yml pr-hygiene.yml pr-review.yml site.yml test.yml; do
  state=$(gh api "repos/$REPO/actions/workflows/$wf" --jq .state 2>/dev/null || echo missing)
  # disabled_fork is GitHub's own and can lift (when the default branch changes, for one):
  # only disabled_manually stays.
  case $state in
    disabled_manually) echo "  $wf: $state" ;;
    missing) echo "  $wf: not on GitHub" ;;
    *) gh api -X PUT "repos/$REPO/actions/workflows/$wf/disable" --silent && echo "  $wf: disabled ($state before)" ;;
  esac
done

echo "== ajustes de merge y rama por defecto"
gh api -X PATCH "repos/$REPO" --silent \
  -F allow_squash_merge=true -F allow_merge_commit=true -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true -F allow_auto_merge=true -F allow_update_branch=true \
  -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=COMMIT_MESSAGES \
  -f merge_commit_title=PR_TITLE -f merge_commit_message=PR_BODY \
  -f default_branch=dev

echo "== etiquetas"
label() { gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force >/dev/null && echo "  $1"; }
label area/gpu    1d76db "GPU: gpu-host, metal2vulkan, Turnip"
label area/kernel 5319e7 "ikernel"
label area/app    0e8a16 "Android app (app/)"
label area/fwprep c5def5 "Firmware preparation (tools/fwprep)"
label area/perf   d93f0b "Rendimiento: FPS, CPU, memoria, temperatura"
label area/docs   0075ca "Documentación"
label area/ci     ededed "CI y configuración de GitHub"
label spec        fbca04 "Tiene spec en docs/poco-x5/specs"
label upstream    bfd4f2 "Candidato a proponerse a tiann/iDroid"

echo "== rulesets"
CHECKS='[{"context":"Branch flow"},{"context":"Hygiene"},{"context":"ikernel"},{"context":"Host tests build"},{"context":"fwprep"},{"context":"Host tests (arm64)"}]'
ruleset() {  # name, refs (JSON array), allowed merge methods (JSON array)
  local body id
  body=$(cat <<JSON
{
  "name": "$1",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": {"ref_name": {"include": $2, "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true,
      "allowed_merge_methods": $3}},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": $CHECKS}}
  ]
}
JSON
)
  id=$(gh api "repos/$REPO/rulesets" --jq ".[] | select(.name == \"$1\") | .id")
  if [ -n "$id" ]; then
    gh api -X PUT "repos/$REPO/rulesets/$id" --input - --silent <<<"$body" && echo "  $1: updated"
  else
    gh api -X POST "repos/$REPO/rulesets" --input - --silent <<<"$body" && echo "  $1: created"
  fi
}
ruleset "dev: integración"        '["refs/heads/dev"]'                     '["squash","merge"]'
ruleset "test y main: promoción"  '["refs/heads/test","refs/heads/main"]'  '["merge"]'

echo "Listo: https://github.com/$REPO/settings/rules"
