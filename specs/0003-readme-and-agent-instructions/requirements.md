# 0003 README and agent instructions: requirements

Status: Draft (2026-12-23)

Depends on: 0001 (directory layout, unit READMEs, the scan workflow, the rule against identifying values).

## Why

Two kinds of reader arrive at this repository. A person wants to know what it is, whether it is worth their time, and how to try it. A coding agent wants exact commands, boundaries, and a definition of done. Both start at the README.

A long checklist of everything a README could contain (overview, quick start, repository map, workflow, testing, configuration, architecture, operations, contributing, troubleshooting) is a good list of questions and a bad table of contents. Used as a template it produces a long page of headings, half of them empty, that nobody enjoys and agents skim past.

Today the root README is 158 lines, and 98 of them are one deployment section that mostly documents individual stacks. There is no file of instructions for any coding agent.

This spec decides what each document is for, where each of those questions gets answered, and how the answers stay true.

## Principles

- **One home per fact.** A fact is written once. Everything else links to it.
- **Explain in the README, instruct in the agent file, detail in the unit, decide in the spec.**
- **Nothing empty.** A heading exists because there is something under it worth reading.
- **Precise enough for an agent, pleasant enough for a person.** These pull the same way more often than not: exact commands and real paths serve both.

## Requirements

### R1. The root README is short and whole

As a visitor, I want to understand the project and get something running from one page I can read in a few minutes.

- R1.1 It answers, in this order: what this is and who it is for; what is in it; how to try it; how the parts fit; how to work in it; how to reuse a part; where agents get their instructions.
- R1.2 It is at most 150 lines and has at most seven second-level headings and no deeper ones.
- R1.3 It opens with a plain statement of what the project does, before any badge, table, or heading.
- R1.4 Every command in it can be pasted and run as written, and is one the workflows also run.
- R1.5 It contains one diagram of how the parts fit, and no other.
- R1.6 Badges appear only if they report live state (a build result, the license), and never more than three.

### R2. Nothing skeletal, anywhere

- R2.1 No document in the repository contains a heading with no content, or content that only promises content ("to do", "coming soon", "not applicable").
- R2.2 A topic that does not apply is absent. It is added when it becomes true.
- R2.3 A section that grows past its use moves to the document that owns the subject, leaving a link.

### R3. Every topic has a named home

- R3.1 The design assigns each topic in the checklist to exactly one document, or records that it does not apply yet.
- R3.2 Unit READMEs follow 0001's six sections as an order, not a quota: a section with nothing to say is left out.
- R3.3 A unit README may add a troubleshooting section only for failures that have happened, each with its cause and fix.

### R4. Agent instructions have one source

As someone using Claude Code or GitHub Copilot here, I want both tools to load the same rules without my maintaining two copies.

- R4.1 The rules are written once, in one file at the repository root.
- R4.2 Claude Code and GitHub Copilot are the coding tools this project is maintained with. `CLAUDE.md` and `.github/copilot-instructions.md` each deliver the rules to their tool. Each either imports the source or is generated from it.
- R4.3 A tool file may add lines that apply only to that tool, below the shared rules and clearly marked.
- R4.4 A generated file says on its first line that it is generated and which file to edit.
- R4.5 The repository holds no directory or file that exists only for another coding tool's conventions. In particular it has no `.kiro/` directory, no steering files, and specs stay in `specs/`. Other tools get the rules to the extent they read the source file on their own.

### R5. Agent instructions are rules, and few

- R5.1 The source file is at most 80 lines.
- R5.2 It covers: where to look first; what to do before changing anything; boundaries; what not to touch; how to verify; when to stop and ask; what done means; how issues are used.
- R5.3 It states rules and links to the README or a spec for the reasons. It does not repeat the repository map, the quick start, or anything else the README holds.
- R5.4 Every rule in it is one an agent could break. Advice that any competent contributor would follow anyway is left out.

### R6. The voice

- R6.1 Documents address the reader directly, in the active voice, in the present tense.
- R6.2 They prefer an example to a description and a command to an explanation of a command.
- R6.3 They contain no sales language and no statement about the project's quality.
- R6.4 They follow 0001's rule against identifying values, using its placeholders.

### R7. Kept true

- R7.1 A change that alters a command, a path, an input, or a rule updates the document that owns it in the same change.
- R7.2 A check on every push and pull request fails when: a README is over its limits; a heading is empty; a placeholder phrase appears; a relative link points nowhere; a command named in the root README is not a script in any unit; or a tool file is out of step with the source.
- R7.3 The same check runs locally.

### R8. Recommendations and commits are tracked in issues

As the owner, I want every recommendation made while working here to be written down where I will find it, and every feature's commits to be traceable from one place.

- R8.1 A feature or change that is recommended during a working session and not implemented in that session is recorded as a GitHub issue before the session ends.
- R8.2 An issue states why the work matters, what to do as a checklist, and how to tell it is done. It links the spec that covers it, if there is one.
- R8.3 Work on a feature starts from its issue. If none exists, one is opened first.
- R8.4 Every commit that implements a feature names its issue, and the pull request that completes it closes it, so the issue lists the commits that delivered it.
- R8.5 An issue that already covers the work is updated, not duplicated.
- R8.6 Issues follow the rule against identifying values, as every tracked file does.
- R8.7 These rules are part of the agent instructions (R5), so they bind Claude Code and Copilot alike.
- R8.8 Every pull request into `main` links at least one issue with a closing keyword. A check fails a pull request that links none, and a release is refused if a merged pull request has none.
- R8.9 Sprints are tracked with an iteration field on a GitHub Project: two weeks each, each named `Sprint MM-DD-YY` after its start date. Milestones are not used for sprints. An issue's sprint is set on the project, and when a sprint ends a script moves its unfinished issues to the next: unassigned ones at once, assigned ones only after the assignee gives a status update that is posted on the issue. Each moved issue gets a comment naming both sprints and a `carried-over` label.
- R8.10 A change request covers one or more issues and is recorded on each as a label, `cr:<six digits>`, set by a maintainer. It is a label, not a project field, because a workflow can read a label with the run's own token and cannot read a project (spec 0001, R10).
- R8.11 A branch is named `<github-handle>/<short-description>`, in lower case with hyphens. The prefix is the handle of the person or automation that owns the branch.

## Out of scope

- Writing the unit READMEs. 0001 does that; this spec constrains them.
- Rules scoped to part of the tree (per-directory instruction files). Add them when the root file would otherwise pass its limit.
- A contributing guide, issue templates, a changelog, and a code of conduct. Each is added when the repository is public and has outside contributors, as its own file.
- The website's rendering of any of these documents.
