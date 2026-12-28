---
type: practice
updated: 2026-12-23
tags: [practice, release, change-management]
---

# Releasing to production

Production changes only through a release: a tag on a commit that is already in `main`, carrying an approved change request.

## Before you release

- The change is merged and has deployed to the dev stage.
- Every issue behind it is labelled `cr:<six digits>` with the change request you are releasing under. See [[Issues, sprints and change requests]].

## How to release

Put the change request ID in the tag message and push the tag:

```
git tag -a v1.4.0 -m "Change-Request-ID: 123456"
git push origin v1.4.0
```

Or run the deploy workflow by hand with the stage set to production, the tag, and the ID.

## What the release checks

The release stops before anything deploys if any of these is not true:

1. The tag starts with `v` and points at a commit in `main`.
2. The change request ID is exactly six digits.
3. Every pull request merged since the previous release links an issue.
4. Each of those issues is labelled with this release's change request.
5. The [[Dependency gate]] passes for the tagged commit.

## What gets deployed

The units that changed since the previous release tag, and this vault's notes. The change request ID appears in the summary of every job.

## Good to know

- A release covers one change request. Work approved under two change requests needs two releases, tagged in order.
- The first release has no earlier tag to compare with, so it deploys every unit and skips the issue checks.
