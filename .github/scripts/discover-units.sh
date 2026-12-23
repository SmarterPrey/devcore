#!/usr/bin/env bash
# Lists the units to deploy, as JSON on stdout: {"tier1":[...],"tier2":[...],"any":true|false}.
#
# A unit is a directory holding a deploy.json. It is selected when a changed file is inside it or
# matches one of its "watch" entries (a path ending in "/" is a prefix; anything else is an exact file).
#
# Inputs (environment): EVENT (push | workflow_dispatch), BEFORE and AFTER (commit ids, for push),
# UNIT (for workflow_dispatch: a unit path, or "all").
set -euo pipefail

units=$(git ls-files | { grep -E '(^|/)deploy\.json$' || true; } | while read -r f; do
  jq -c --arg path "$(dirname "$f")" '{path: $path, roleVariable, tier, arm64: (.arm64 // false), watch: (.watch // [])}' "$f"
done | jq -sc .)

select_all=false
changed='[]'
if [ "${EVENT:-push}" = "workflow_dispatch" ]; then
  if [ "${UNIT:-all}" = "all" ]; then
    select_all=true
  else
    changed=$(jq -nc --arg u "$UNIT" '[$u + "/"]')
  fi
elif [ -z "${BEFORE:-}" ] || [ "$BEFORE" = "0000000000000000000000000000000000000000" ] \
  || ! git cat-file -e "$BEFORE^{commit}" 2>/dev/null; then
  # New branch or rewritten history: there is no earlier commit to compare with.
  select_all=true
else
  changed=$(git diff --name-only "$BEFORE" "$AFTER" | jq -R . | jq -sc .)
fi

echo "$units" | jq -c --argjson all "$select_all" --argjson changed "$changed" '
  def hit($u): $all or any($changed[]; . as $f
    | ($f | startswith($u.path + "/"))
      or any($u.watch[]; . as $w | if ($w | endswith("/")) then ($f | startswith($w)) else $f == $w end));
  [ .[] | select(hit(.)) | {path, roleVariable, tier, arm64} ] as $sel
  | { tier1: [ $sel[] | select(.tier == 1) | del(.tier) ],
      tier2: [ $sel[] | select(.tier != 1) | del(.tier) ],
      any: ($sel | length > 0) }'
