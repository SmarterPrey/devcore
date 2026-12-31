---
type: practice
updated: 2026-12-23
tags: [practice, git, github]
---

# Trunk-based development

There is one long-lived branch, `main`. All work happens on short-lived branches that merge back through a pull request.

## The flow

1. Start from an issue. See [[Issues, sprints and change requests]].
2. Create a branch from `main`, named `<github-handle>/<short-description>`, and keep it small.
3. Open a pull request with `Closes #<number>` in its description.
4. Three checks must pass before it can merge: `linked-issue`, `assess` (the [[Dependency gate]]), and `synth`, which builds and synthesizes every CDK part.
5. Merge. The changed units deploy to the dev stage.
6. Delete the branch.

## Branch names

Branches are named `<github-handle>/<short-description>`, in lower case with hyphens, for example `<handle>/naming-conventions`. The prefix is the handle of whoever owns the branch. The prefix shows who owns a branch at a glance and groups each person's branches together. Branches opened by automation follow the same shape, with the automation's name as the prefix.

## What protects `main`

- It cannot be deleted or force-pushed.
- All three checks are required, so a change can only arrive through a pull request.

## Why trunk-based

- **One merge per change.** With a branch per environment, every change is merged once per environment and the branches drift apart.
- **The stage is not the branch.** What triggers a run decides where it deploys: a merge goes to the dev stage, a release goes to production. See [[Releasing to production]].
- **Small changes are easier to review and to trace.** Each pull request maps to one issue.
