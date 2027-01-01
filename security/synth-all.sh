#!/usr/bin/env bash
# Writes every CDK app's templates to <output>/<path of the app>/, for the infrastructure scan.
# Install each lockfile first. Fails if an app does not synthesize or writes no template.
#
#   security/synth-all.sh <output directory>
set -euo pipefail
out=$(mkdir -p "$1" && cd "$1" && pwd)
cd "$(git rev-parse --show-toplevel)"
# shellcheck disable=SC2016  # $1 and $2 belong to the inner shell
git ls-files | grep -E '(^|/)cdk\.json$' | xargs -n1 dirname | xargs -P 4 -I{} bash -c '
  set -euo pipefail
  cd "$2" && npm run --silent synth -- --quiet --output "$1/$2" </dev/null
  ls "$1/$2"/*.template.json >/dev/null
  echo "$2"' _ "$out" {}
