#!/usr/bin/env bash
# Sprint housekeeping for the GitHub Project linked to this repository.
#
#   sprint.sh status      List the unfinished issues in the sprint that is ending.
#   sprint.sh rollover    Run by whoever closes the sprint. Unassigned unfinished issues move to the
#                         next sprint with a comment. Assigned ones stay where they are, and each
#                         assignee is asked, once, to run "update".
#   sprint.sh update      Run by each assignee. For every unfinished issue assigned to you, a status
#                         update is required; it is posted as a comment and the issue then moves to
#                         the next sprint.
#
# Options:
#   --from "<sprint name>"   The sprint that is ending. Default: the most recent sprint that has ended
#                            and still holds unfinished issues; otherwise the sprint in progress.
#   --dry-run                Show what would happen and change nothing.
#   --issue <number> --message "<text>"   With update: one issue, without the prompt.
#   --project <number>       Only needed when the repository is linked to more than one project.
#
# Runs under your own GitHub sign-in: a workflow's token cannot read a project, and this project
# stores no keys. One-time setup: gh auth refresh -s project
#
# An issue is unfinished when it is open and its Status is not Done. Every issue that moves gets
# the label "carried-over" and a comment naming both sprints, because GitHub keeps no record of a
# change of sprint on the issue itself.
set -euo pipefail

SPRINT_FIELD="Sprint"; STATUS_FIELD="Status"; DONE="Done"; LABEL="carried-over"; MIN_UPDATE=20
die() { echo "sprint: $1" >&2; exit 1; }

cmd=${1:-}; [ $# -gt 0 ] && shift
from_name=""; dry=false; only_issue=""; message=""; project_number=""
while [ $# -gt 0 ]; do
  case "$1" in
    --from) from_name=${2:?}; shift 2 ;;
    --dry-run) dry=true; shift ;;
    --issue) only_issue=${2:?}; shift 2 ;;
    --message) message=${2:?}; shift 2 ;;
    --project) project_number=${2:?}; shift 2 ;;
    *) die "unknown option $1" ;;
  esac
done
case "$cmd" in status|rollover|update) ;; *) sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac

repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
me=$(gh api user --jq .login)

# ---- the project linked to this repository
# shellcheck disable=SC2016  # GraphQL variables, not shell
projects=$(gh api graphql -f owner="${repo%/*}" -f name="${repo#*/}" -f query='
  query($owner:String!,$name:String!){repository(owner:$owner,name:$name){
    projectsV2(first:20){nodes{id number title closed}}}}' \
  --jq '[.data.repository.projectsV2.nodes[] | select(.closed | not)]') \
  || die "cannot read projects. Run: gh auth refresh -s project"
if [ -n "$project_number" ]; then
  projects=$(jq --argjson n "$project_number" '[.[] | select(.number == $n)]' <<<"$projects")
fi
[ "$(jq length <<<"$projects")" = "1" ] || die "expected one project linked to $repo; use --project <number>"
project_id=$(jq -r '.[0].id' <<<"$projects")

# ---- sprints
# shellcheck disable=SC2016
field=$(gh api graphql -f id="$project_id" -f field="$SPRINT_FIELD" -f query='
  query($id:ID!,$field:String!){node(id:$id){... on ProjectV2{field(name:$field){
    ... on ProjectV2IterationField{id configuration{
      iterations{id title startDate duration} completedIterations{id title startDate duration}}}}}}}' \
  --jq '.data.node.field')
field_id=$(jq -r '.id // empty' <<<"$field")
[ -n "$field_id" ] || die "the project has no iteration field named $SPRINT_FIELD"
today=$(date -u +%Y-%m-%d)
# Every sprint, oldest first, with the day after its last day.
sprints=$(jq -c '[.configuration.iterations[], .configuration.completedIterations[]]
  | map(. + {end: ((.startDate | strptime("%Y-%m-%d") | mktime) + .duration * 86400 | strftime("%Y-%m-%d"))})
  | sort_by(.startDate)' <<<"$field")

# ---- items
items='[]'; cursor=""
while :; do
  # shellcheck disable=SC2016
  page=$(gh api graphql -f id="$project_id" -f sprint="$SPRINT_FIELD" -f status="$STATUS_FIELD" ${cursor:+-f after="$cursor"} -f query='
    query($id:ID!,$sprint:String!,$status:String!,$after:String){node(id:$id){... on ProjectV2{
      items(first:100, after:$after){pageInfo{hasNextPage endCursor} nodes{id
        content{__typename ... on Issue{number title state url repository{nameWithOwner} assignees(first:20){nodes{login}}}}
        sprint: fieldValueByName(name:$sprint){... on ProjectV2ItemFieldIterationValue{iterationId}}
        status: fieldValueByName(name:$status){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}' \
    --jq '.data.node.items')
  items=$(jq -c --argjson page "$page" --arg done "$DONE" '. + [$page.nodes[]
    | select(.content.__typename == "Issue" and .content.state == "OPEN" and (.status.name // "") != $done and .sprint != null)
    | {item: .id, sprint: .sprint.iterationId, number: .content.number, title: .content.title, url: .content.url,
       repo: .content.repository.nameWithOwner, assignees: [.content.assignees.nodes[].login]}]' <<<"$items")
  [ "$(jq -r .pageInfo.hasNextPage <<<"$page")" = "true" ] || break
  cursor=$(jq -r .pageInfo.endCursor <<<"$page")
done

# ---- which sprint is ending, and which comes next
if [ -n "$from_name" ]; then
  from=$(jq -c --arg t "$from_name" '[.[] | select(.title == $t)][0] // empty' <<<"$sprints")
  [ -n "$from" ] || die "no sprint named '$from_name'"
else
  from=$(jq -c --arg today "$today" --argjson items "$items" '
    ([.[] | select(.end <= $today) | select(.id as $id | any($items[]; .sprint == $id))] | last)
    // ([.[] | select(.startDate <= $today and .end > $today)] | first) // empty' <<<"$sprints")
  [ -n "$from" ] || die "no sprint has ended with unfinished issues, and none is in progress; use --from"
fi
to=$(jq -c --argjson from "$from" '[.[] | select(.startDate > $from.startDate)][0] // empty' <<<"$sprints")
[ -n "$to" ] || die "there is no sprint after $(jq -r .title <<<"$from"). Add one in the project's settings first"
from_id=$(jq -r .id <<<"$from"); from_title=$(jq -r .title <<<"$from")
to_id=$(jq -r .id <<<"$to"); to_title=$(jq -r .title <<<"$to")
if ! [[ "$to_title" =~ ^Sprint\ [0-9]{2}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "sprint: note: '$to_title' is not named Sprint MM-DD-YY; rename it in the project's settings" >&2
fi
open=$(jq -c --arg id "$from_id" '[.[] | select(.sprint == $id)] | sort_by(.number)' <<<"$items")

move() { # <item json> <comment body>
  local item=$1 body=$2 number repo_of
  number=$(jq -r .number <<<"$item"); repo_of=$(jq -r .repo <<<"$item")
  if $dry; then echo "  would move #$number to $to_title and comment:"; sed 's/^/    | /' <<<"$body"; return; fi
  gh issue comment "$number" -R "$repo_of" --body "$body" >/dev/null
  gh label create "$LABEL" -R "$repo_of" --color BFD4F2 \
    --description "Not finished in its sprint and moved to the next" >/dev/null 2>&1 || true
  gh issue edit "$number" -R "$repo_of" --add-label "$LABEL" >/dev/null
  # The comment is posted before the move, so an issue never changes sprint without its record.
  # shellcheck disable=SC2016
  gh api graphql -f project="$project_id" -f item="$(jq -r .item <<<"$item")" -f field="$field_id" -f iteration="$to_id" -f query='
    mutation($project:ID!,$item:ID!,$field:ID!,$iteration:String!){updateProjectV2ItemFieldValue(input:{
      projectId:$project,itemId:$item,fieldId:$field,value:{iterationId:$iteration}}){projectV2Item{id}}}' >/dev/null
  echo "  moved #$number to $to_title"
}

echo "Ending: $from_title (through $(jq -r .end <<<"$from" | xargs -I{} date -u -j -v-1d -f %Y-%m-%d {} +%Y-%m-%d 2>/dev/null || date -u -d "$(jq -r .end <<<"$from") -1 day" +%Y-%m-%d))   Next: $to_title"
$dry && echo "Dry run: nothing will change."

case "$cmd" in
status)
  [ "$(jq length <<<"$open")" != "0" ] || { echo "No unfinished issues."; exit 0; }
  jq -r '.[] | "  #\(.number)  \(if (.assignees | length) == 0 then "unassigned" else (.assignees | map("@" + .) | join(", ")) end)  \(.title)"' <<<"$open"
  ;;

rollover)
  echo "Unassigned:"
  n=0
  while read -r item; do
    n=$((n + 1))
    move "$item" "Not finished in **$from_title** and unassigned, so it moved to **$to_title** at sprint rollover."
  done < <(jq -c '.[] | select((.assignees | length) == 0)' <<<"$open")
  [ "$n" != "0" ] || echo "  none"
  echo "Assigned, waiting on a status update:"
  n=0
  while read -r item; do
    n=$((n + 1))
    number=$(jq -r .number <<<"$item"); repo_of=$(jq -r .repo <<<"$item")
    who=$(jq -r '.assignees | map("@" + .) | join(" ")' <<<"$item")
    marker="<!-- sprint-status-request:$from_id -->"
    # Ask once per sprint: a second rollover run does not repeat the request.
    if gh issue view "$number" -R "$repo_of" --json comments --jq '.comments[].body' | grep -qF "$marker"; then
      echo "  #$number  $who  already asked"; continue
    fi
    body="$who this issue was not finished in **$from_title**. It stays there until you give a status update: run \`.github/scripts/sprint.sh update\` and say what was done and why it was not finished. It then moves to **$to_title**.
$marker"
    if $dry; then echo "  would ask $who on #$number"; continue; fi
    gh issue comment "$number" -R "$repo_of" --body "$body" >/dev/null
    echo "  #$number  asked $who"
  done < <(jq -c '.[] | select((.assignees | length) > 0)' <<<"$open")
  [ "$n" != "0" ] || echo "  none"
  ;;

update)
  mine=$(jq -c --arg me "$me" '[.[] | select(.assignees | index($me))]' <<<"$open")
  if [ -n "$only_issue" ]; then
    mine=$(jq -c --argjson n "$only_issue" '[.[] | select(.number == $n)]' <<<"$mine")
    [ "$(jq length <<<"$mine")" = "1" ] || die "#$only_issue is not an unfinished issue assigned to @$me in $from_title"
  elif [ -n "$message" ]; then
    die "--message needs --issue"
  fi
  [ "$(jq length <<<"$mine")" != "0" ] || { echo "Nothing assigned to @$me is unfinished in $from_title."; exit 0; }
  while read -r item <&3; do
    echo "#$(jq -r .number <<<"$item")  $(jq -r .title <<<"$item")"
    echo "  $(jq -r .url <<<"$item")"
    text=$message
    # A status update is required: the issue does not move without one.
    while [ "${#text}" -lt "$MIN_UPDATE" ]; do
      [ -z "$message" ] || die "the status update must be at least $MIN_UPDATE characters"
      [ -t 0 ] || die "no terminal to ask on; use --issue <number> --message \"<text>\""
      read -r -p "  Status update (what was done, why it was not finished; $MIN_UPDATE characters or more): " text
    done
    move "$item" "**Status update for $from_title** from @$me:

$text

Not finished in **$from_title**; moved to **$to_title**."
  done 3< <(jq -c '.[]' <<<"$mine")
  ;;
esac
