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

### Closing a sprint

An issue is unfinished when it is open and its status is not Done. Unfinished issues do not move by themselves; a script in the repository, `sprint.sh`, does it in two steps.

1. **Whoever closes the sprint runs `sprint.sh rollover`.** Unassigned unfinished issues move to the next sprint, each with a comment saying so. Each assigned issue stays where it is, and its assignee is asked on the issue, once, for a status update.
2. **Each assignee runs `sprint.sh update`.** For every unfinished issue assigned to them, it asks what was done and why the issue was not finished. The answer is required. It is posted on the issue, and only then does the issue move to the next sprint.

Every issue that moves gets a comment naming both sprints and the label `carried-over`. GitHub keeps no record of a change of sprint on the issue, so the comment and label are that record, and the label shows how often work slips.

`sprint.sh status` lists what is unfinished, and `--dry-run` shows what either step would do without changing anything.

The script runs under a person's own GitHub sign-in. A workflow cannot do this job: its token cannot read a project, and no key is stored to give it access.

Milestones are not used for sprints.

## Change requests

A change request approves work for production. It has a six-digit ID and covers one or more issues.

- A maintainer labels each covered issue `cr:<six digits>`.
- A production release names one change request. It is refused unless every issue behind it carries that label. See [[Releasing to production]].

## Why a label and not a project field

Sprint data lives on the project, and a workflow cannot read a project with the run's own token. A label is on the issue, a workflow can read it without any stored key, and only maintainers can set it.
