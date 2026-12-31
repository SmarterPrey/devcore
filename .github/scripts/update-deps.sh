#!/usr/bin/env bash
# Updates npm packages in every directory with a package-lock.json, within the ranges each
# package.json allows, then builds, checks and synthesizes each one. It changes lockfiles only and
# commits nothing. It ends with the updates it leaves to you: major versions and GitHub Actions.
#
#   .github/scripts/update-deps.sh                all directories
#   .github/scripts/update-deps.sh AgentRegistries [...]
#   MIN_AGE_DAYS=0 .github/scripts/update-deps.sh    for a security fix released this week
#
# Releases younger than MIN_AGE_DAYS (default 7) are skipped, so a bad one can be caught first, and
# install scripts do not run. A directory whose package.json requires a younger release is left as it
# is until that release is old enough. Needs node, jq and, for the list of actions, a signed-in gh.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

age=${MIN_AGE_DAYS:-7}
[[ $age =~ ^[0-9]+$ ]] || { echo "MIN_AGE_DAYS must be a whole number of days." >&2; exit 2; }
BEFORE=$(node -p "new Date(Date.now() - $age * 864e5).toISOString()")
LOGS=$(mktemp -d)
export BEFORE LOGS

if [ $# -gt 0 ]; then
  dirs=$(printf '%s\n' "${@%/}")
else
  dirs=$(git ls-files | grep -E '(^|/)package-lock\.json$' | xargs -n1 dirname)
fi
while read -r dir; do
  [ -f "$dir/package-lock.json" ] || { echo "No package-lock.json in $dir." >&2; exit 2; }
  git diff --quiet HEAD -- "$dir/package-lock.json" || { echo "$dir/package-lock.json has uncommitted changes." >&2; exit 2; }
done <<<"$dirs"

update_one() {
  local dir=$1 log
  log="$LOGS/${1//\//_}"
  cd "$dir"
  if {
    npm update --package-lock-only --ignore-scripts --before="$BEFORE" &&
      npm ci --ignore-scripts &&
      npm run build --if-present &&
      npm run check --if-present &&
      npm run validate --if-present &&
      npm run synth
  } >"$log" 2>&1; then
    echo "ok      $dir"
  elif grep -q 'npm error code ETARGET' "$log" && git diff --quiet HEAD -- package-lock.json; then
    echo "waiting $dir: $(grep -m1 -oE 'No matching version found for [^ ]+' "$log" | sed 's/.* for //') has no release old enough yet; not updated"
  else
    echo "FAILED  $dir (log: $log)"
    return 1
  fi
}
export -f update_one

echo "Updating to releases from before $BEFORE"
status=0
# shellcheck disable=SC2016  # expanded by the inner shell
xargs -P 4 -I{} bash -c 'update_one "$1"' _ {} <<<"$dirs" || status=1

echo
echo "Changed:"
while read -r dir; do
  git show "HEAD:$dir/package-lock.json" >"$LOGS/old.json"
  node - "$dir" "$LOGS/old.json" "$dir/package-lock.json" <<'JS'
const fs = require('node:fs');
const [dir, before, after] = process.argv.slice(2);
const [a, b] = [before, after].map((f) => JSON.parse(fs.readFileSync(f, 'utf8')).packages);
const direct = new Set(Object.entries(b).filter(([k]) => !k.includes('node_modules/'))
  .flatMap(([, v]) => Object.keys({ ...v.dependencies, ...v.devDependencies })));
const older = (x, y) => {
  const [p, q] = [x, y].map((v) => v.split(/[.+-]/).slice(0, 3).map(Number));
  const i = p.findIndex((n, j) => n !== q[j]);
  return i >= 0 && q[i] < p[i];
};
let others = 0;
for (const [key, { version }] of Object.entries(b)) {
  const old = a[key]?.version;
  if (!key.includes('node_modules/') || !old || !version || old === version) continue;
  const name = key.replace(/^node_modules\//, '');
  if (older(old, version)) console.log(`  ${dir}: ${name} ${old} -> ${version}  OLDER: check before you commit`);
  else if (direct.has(name)) console.log(`  ${dir}: ${name} ${old} -> ${version}`);
  else others++;
}
if (others) console.log(`  ${dir}: and ${others} indirect`);
JS
done <<<"$dirs"

echo
echo "Major versions to update by hand:"
while read -r dir; do
  (cd "$dir" && npm outdated --json 2>/dev/null || true) |
    jq -r 'to_entries[] | .key as $k | (.value | if type == "array" then .[] else . end)
      | select(.current and (.current | split(".")[0]) != (.latest | split(".")[0])) | "  \($k) \(.current) -> \(.latest)"'
done <<<"$dirs" | sort -u

echo
echo "GitHub Actions to update by hand:"
# An action is named by its major version (@v7), or pinned to a commit with its release in a comment
# (@<commit> # v7.0.1). A pinned one is listed whenever there is any newer release.
grep -rhoE 'uses: [A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+@(v[0-9]+|[0-9a-f]{40} # v[0-9.]+)' .github/workflows |
  sed -E 's/uses: //; s/@[0-9a-f]{40} # /@/' | sort -u |
  while IFS=@ read -r repo have; do
    latest=$(gh api "repos/$repo/releases/latest" --jq .tag_name 2>/dev/null) || { echo "  $repo: could not read its latest release"; continue; }
    case $have in *.*) same=$latest ;; *) same=${latest%%.*} ;; esac
    if [ "$same" != "$have" ]; then echo "  $repo $have -> $latest"; fi
  done

exit $status
