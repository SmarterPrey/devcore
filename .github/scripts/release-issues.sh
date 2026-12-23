#!/usr/bin/env bash
# Refuses a release when something merged since the previous release has no linked issue, or when
# a linked issue is not covered by this release's change request.
#
# Walks the commits on main between two releases. Each must have arrived through a pull request,
# and each pull request must link at least one issue (a closing keyword such as "Closes #12" in its
# description, or the Development box). Each of those issues must carry the label cr:<id>, where
# <id> is the change request the release was tagged with. Only maintainers can set labels, so the
# label is the record that the issue was approved under that change request.
# Writes the list to the run summary; prints nothing on stdout.
#
# Arguments: <previous release commit> <this release commit> <change request ID>.
# Needs GH_TOKEN and GITHUB_REPOSITORY.
set -euo pipefail
previous=$1; ref=$2; cr=$3
owner=${GITHUB_REPOSITORY%/*}; name=${GITHUB_REPOSITORY#*/}
summary=${GITHUB_STEP_SUMMARY:-/dev/null}
# shellcheck disable=SC2016  # GraphQL variables, not shell
query='query($owner:String!,$name:String!,$oid:GitObjectID!){repository(owner:$owner,name:$name){object(oid:$oid){... on Commit{
  associatedPullRequests(first:5){nodes{number title merged closingIssuesReferences(first:20){nodes{number labels(first:50){nodes{name}}}}}}}}}}'

rows=""; missing=""; uncovered=""; seen=" "
for sha in $(git rev-list --first-parent --reverse "$previous..$ref"); do
  prs=$(gh api graphql -f query="$query" -f owner="$owner" -f name="$name" -f oid="$sha" \
    --jq '[.data.repository.object.associatedPullRequests.nodes[] | select(.merged)]')
  if [ "$(jq length <<<"$prs")" = "0" ]; then
    rows+="| commit \`${sha:0:7}\` | none: not merged through a pull request | |"$'\n'
    missing+=" commit ${sha:0:7};"
    continue
  fi
  while read -r pr; do
    number=$(jq -r .number <<<"$pr")
    case "$seen" in *" $number "*) continue ;; esac
    seen+="$number "
    issues=$(jq -r '[.closingIssuesReferences.nodes[] | "#\(.number)"] | join(", ")' <<<"$pr")
    if [ -z "$issues" ]; then
      rows+="| #$number | none | |"$'\n'
      missing+=" pull request #$number;"
    else
      others=$(jq -r --arg want "cr:$cr" '[.closingIssuesReferences.nodes[]
        | select(([.labels.nodes[].name] | index($want)) == null) | "#\(.number)"] | join(", ")' <<<"$pr")
      if [ -z "$others" ]; then
        rows+="| #$number | $issues | yes |"$'\n'
      else
        rows+="| #$number | $issues | no: $others lacks \`cr:$cr\` |"$'\n'
        uncovered+=" $others (pull request #$number);"
      fi
    fi
  done < <(jq -c '.[]' <<<"$prs")
done

{
  echo "### Changes in this release"
  echo ""
  echo "| Pull request | Issues | Covered by change request $cr |"
  echo "|---|---|---|"
  printf '%s' "$rows"
  echo ""
} >> "$summary"

if [ -n "$missing" ]; then
  echo "::error::Release refused. No linked issue for:${missing%;}. Link an issue to each pull request, then run the release again." >&2
  exit 1
fi
if [ -n "$uncovered" ]; then
  echo "::error::Release refused. Not labelled cr:$cr:${uncovered%;}. Label each issue with the change request that covers it, or release under the right one." >&2
  exit 1
fi
