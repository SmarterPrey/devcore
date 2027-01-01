#!/usr/bin/env bash
# Builds the garden into a website with Quartz. Used by .github/workflows/publish-site.yml.
#
#   site/build.sh            writes the site to site/public
#   site/build.sh --serve    also serves it at http://localhost:8080 for a preview
#
# SITE_ADDRESS is where the site will be published, without https://. The workflow sets it.
#
# Needs git and Node.js 22.22 or later. Quartz is downloaded once, to site/.quartz.
set -euo pipefail
cd "$(dirname "$0")"

# Stop on a link to a note that does not exist. Quartz would publish it as plain text.
node check-links.mjs

# Quartz v5.6.0. The commit is pinned, so a moved tag cannot change what runs.
QUARTZ_COMMIT=c133b7950103698a4fdeb8262f14642c1523d9da

if [ "$(git -C .quartz rev-parse HEAD 2>/dev/null || true)" != "$QUARTZ_COMMIT" ] || [ ! -d .quartz/node_modules ]; then
  rm -rf .quartz
  git init -q .quartz
  git -C .quartz fetch -q --depth 1 https://github.com/jackyzha0/quartz.git "$QUARTZ_COMMIT"
  git -C .quartz -c advice.detachedHead=false checkout -q FETCH_HEAD
  # Install scripts do not run. In the workflow, NPM is "sfw npm", which blocks known malware.
  (cd .quartz && ${NPM:-npm} ci --ignore-scripts --no-audit --no-fund)
fi

# Work on a copy. Quartz wants a home page called index.md, and shows each note's title itself, so
# the note's first heading becomes its title and is not shown twice.
# The copy is outside the repository because Quartz skips files that git ignores.
rm -rf public
content=$(mktemp -d)
trap 'rm -rf "$content"' EXIT
(cd ../garden && find . -name '*.md' -not -path '*/.*') | while IFS= read -r note; do
  mkdir -p "$content/$(dirname "$note")"
  awk '
    NR == FNR { if (!title && /^# /) { title = substr($0, 3); line = FNR }; next }
    FNR == 1 && /^---$/ && title { print; gsub(/"/, "\\\"", title); print "title: \"" title "\""; front = 1; next }
    front && FNR == line { next }
    { print }
  ' "../garden/$note" "../garden/$note" >"$content/$note"
done
mv "$content/Welcome.md" "$content/index.md"

address=${SITE_ADDRESS:-localhost:8080}
[[ "$address" =~ ^[A-Za-z0-9./:-]+$ ]] || { echo "SITE_ADDRESS is not an address: $address" >&2; exit 1; }
sed "s#^  baseUrl: .*#  baseUrl: $address#" quartz.config.yaml >.quartz/site.config.yaml

cd .quartz
npx quartz plugin install --config site.config.yaml
npx quartz build --config site.config.yaml --directory "$content" --output ../public
[ "${1:-}" != --serve ] || node ../serve.mjs
