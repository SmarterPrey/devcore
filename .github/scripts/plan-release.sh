#!/usr/bin/env bash
# Decides what a run deploys and where. Prints lines for $GITHUB_OUTPUT:
#   environment=dev|production   ref=<commit>   tag=<tag or empty>   change_request=<id or empty>
#   previous=<commit of the release tag before this one, or empty>
#
# A push to main, or a manual run, goes to the dev stage.
# Production needs a release tag (v*) on a commit that is in main, and a six-digit change request ID:
#   - push an annotated tag whose message has a line "Change-Request-ID: <six digits>", or
#   - run the workflow by hand with stage=production, the tag, and the ID.
#
# A production release is also refused when a pull request merged since the previous release has
# no linked issue, or its issue is not labelled cr:<id> for this change request (release-issues.sh).
#
# Inputs (environment): EVENT, IN_STAGE, IN_TAG, IN_CR, GH_TOKEN, and GitHub's GITHUB_REF,
# GITHUB_REF_NAME, GITHUB_SHA, GITHUB_REPOSITORY.
set -euo pipefail
fail() { echo "::error::$1" >&2; exit 1; }

environment=dev; ref=$GITHUB_SHA; tag=""; cr=""; previous=""
if [[ "$GITHUB_REF" == refs/tags/* ]]; then
  environment=production; tag=$GITHUB_REF_NAME
elif [ "${EVENT:-}" = "workflow_dispatch" ] && [ "${IN_STAGE:-dev}" = "production" ]; then
  environment=production; tag=${IN_TAG:-}; cr=${IN_CR:-}
fi

if [ "$environment" = "production" ]; then
  [[ "$tag" =~ ^v[0-9A-Za-z._-]+$ ]] || fail "Production needs a release tag that starts with v; got '${tag}'."
  # Fetch the tag itself: a checkout can leave it without its message.
  git fetch --quiet --force origin "refs/tags/$tag:refs/tags/$tag" || fail "Tag $tag does not exist."
  git fetch --quiet origin main
  ref=$(git rev-parse --verify --quiet "refs/tags/$tag^{commit}") || fail "Tag $tag does not point at a commit."
  git merge-base --is-ancestor "$ref" FETCH_HEAD || fail "Tag $tag is not on main. Production deploys only what has been merged."
  if [ -z "$cr" ]; then
    cr=$(git for-each-ref --format='%(contents)' "refs/tags/$tag" \
      | sed -n 's/^[Cc]hange-[Rr]equest-[Ii][Dd]:[[:space:]]*//p' | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')
  fi
  [ -n "$cr" ] || fail "No change request ID. Put 'Change-Request-ID: <six digits>' in the tag message, or give it when running by hand."
  [[ "$cr" =~ ^[0-9]{6}$ ]] || fail "The change request ID must be exactly six digits."
  previous=$(git describe --tags --abbrev=0 --match 'v*' "$ref^" 2>/dev/null || true)
  if [ -n "$previous" ]; then
    previous=$(git rev-parse "$previous^{commit}")
    # Every change since the previous release must trace to an issue labelled with this change request.
    "$(dirname "$0")/release-issues.sh" "$previous" "$ref" "$cr" >&2
  else
    # The first release has no earlier one to compare with, so it sets the baseline.
    echo "::warning::No earlier release tag: the linked-issue check starts with the next release." >&2
  fi
fi

echo "environment=$environment"
echo "ref=$ref"
echo "tag=$tag"
echo "change_request=$cr"
echo "previous=$previous"
