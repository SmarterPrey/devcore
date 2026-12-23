---
type: practice
updated: 2026-12-23
tags: [practice, github, planning]
---

# Issues, sprints and change requests

Work is planned in a GitHub Project and traced through issues. GitHub is the only tracker.

## Issues

An issue is the unit of work. It says why the work matters, what to do as a checklist, and how to tell it is done.

- Any recommendation that is not acted on straight away is recorded as an issue, so it is not lost.
- Commits name their issue with `Refs #<number>`.
- The pull request that finishes the work closes it with `Closes #<number>`.

Only a closing keyword, or the Development box on the issue, counts as a link. `Refs` alone is a mention.

## Sprints

Sprints are an iteration field named `Sprint` on the project: two weeks each, the first starting 2026-12-23.

- Each sprint is named `Sprint MM-DD-YY` after its start date, for example `Sprint 12-23-26`. The date in the name makes sprints sort and read the same way in every view.

- Put an issue in a sprint by setting its `Sprint` value.
- A view filtered on `sprint:@current` always shows the sprint in progress; `@next` shows the one being planned.
- When a sprint ends, move unfinished issues to the next one by hand.

Milestones are not used for sprints.

## Change requests

A change request approves work for production. It has a six-digit ID and covers one or more issues.

- A maintainer labels each covered issue `cr:<six digits>`.
- A production release names one change request. It is refused unless every issue behind it carries that label. See [[Releasing to production]].

## Why a label and not a project field

Sprint data lives on the project, and a workflow cannot read a project with the run's own token. A label is on the issue, a workflow can read it without any stored key, and only maintainers can set it.
