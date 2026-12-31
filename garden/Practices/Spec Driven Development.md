---
type: practice
updated: 2026-12-31
tags: [practice, specs, planning, ai-assistants, comparison]
---

# Spec Driven Development

Spec-driven development means agreeing in writing what to build, and why, before an assistant or a person builds it. This note compares three published methods and proposes a practice for this repository.

**Status: proposed.** It becomes the practice once it has been tried on one real change and recorded in [[Decisions]].

**In short**

- **Keep the specs we have** in `specs/`, and add three steps borrowed from these methods: settle open questions, approve before building, and check the result against the spec.
- **Use GitHub Spec Kit for the trial.** It is the closest match to how this repository already works, and the most widely used.
- **AWS AI-DLC** suits larger teams and regulated work. It adds more process than this repository needs.
- **SpecForge** has the best idea, blocking code changes until a person approves, but it is one person's early project.

## Why write a spec first

- An assistant fills gaps with guesses. A spec moves those guesses to a point where they are cheap to correct.
- The spec outlives the conversation. The next person or assistant can read what was intended.
- A reviewer can compare the result with something.

It also costs time. The first three specs here total about 12,700 words, and none is finished. A spec that is too large delays the work it was meant to help.

## The three methods

| | GitHub Spec Kit | AWS AI-DLC | SpecForge |
|---|---|---|---|
| **What it is** | A toolkit of templates and assistant commands | A full delivery process with its own engine | A plugin that combines ideas from the other two |
| **Maintained by** | GitHub | AWS Labs | One developer |
| **Latest version** | 1.5.1, December 2026 | 2.12.0, December 2026 | 0.6.0. Last change July 2026 |
| **GitHub stars** | About 158,000 | About 7,700 | 1 |
| **License** | MIT | MIT-0 | MIT |
| **Main steps** | Constitution, specify, plan, tasks, implement, converge | Initialization, ideation, inception, construction, operation | Specify, clarify, plan, approve, tasks, analyze, implement, operate |
| **Files it writes** | `specs/<number>-<name>/` and `.specify/` | `aidlc/` | `specforge/` |
| **Approval by a person** | You review after each step. Nothing stops the assistant | A stop after each stage, which needs a real message from you | Code edits are blocked until the spec and plan are approved |
| **Small changes** | A shorter path, and a separate one for bugs | 11 profiles. Express has 7 stages and Feature has 31 | A logged fast track |
| **Claude Code** | Yes | Yes | Yes, its main target |
| **GitHub Copilot** | Yes | Yes, command line and VS Code | Preview in VS Code |
| **Kiro** | Yes, command line | Yes | Not listed |
| **Installs** | A Python command-line tool | A script that installs its own program | A Claude Code plugin |

A **constitution** is Spec Kit's name for a project's standing rules. Here, `AGENTS.md` already does that job. **Converge** means comparing the finished code with the spec, and repeating until they agree.

### GitHub Spec Kit

- **Strength:** its folder layout is nearly the same as ours, and it can be changed with our own templates.
- **Weakness:** approval depends on people stopping to read. A hurried user can run every step in a row.
- **Watch for:** community extensions are not audited. Use only what ships with it.

### AWS AI-DLC

- **Strength:** strong approvals, a full audit trail and coverage through to operations. It handles several people working on one feature.
- **Weakness:** it brings its own folder, state files and vocabulary, which would sit beside our issues, change requests and pipeline and repeat part of their job.
- **Watch for:** its quick install pipes a downloaded script into a shell. A manual copy is also offered.

### SpecForge

- **Strength:** it does not rely on the assistant's good behavior. In Claude Code, a hook refuses code edits until the plan is approved.
- **Weakness:** it is young, has one maintainer and almost no users. In Copilot, the block is not fully tested, and lets edits through if it cannot read the request.
- **Watch for:** depending on it means being ready to maintain it.

## Proposed practice

### When to write a spec

| Change | What to write |
|---|---|
| A fix, a note, a version update or a small addition | An issue |
| A change to one part that has a real design choice | An issue and a short spec: one page in one file |
| A change to several parts, a new part, or anything touching access, security or cost | A full spec: requirements, design and tasks |

If unsure, start with the issue. Write a spec when the issue starts to collect unanswered questions.

### Steps

1. **Open an issue** that says why the work matters.
2. **Write the requirements.** Say what must be true when it is done, and what is out of scope. Leave out how.
3. **Settle open questions.** List them in the spec and answer each one before the design.
4. **Write the design and tasks.** Each task names the requirement it meets.
5. **Check them against each other.** Every requirement has a task, and every task has a requirement.
6. **Approve.** The spec goes in its own pull request. Merging it is the approval, and building starts after that.
7. **Build** in small pull requests that each name the issue.
8. **Compare the result with the spec.** Fix the code or correct the spec, then mark the spec Done.

Approval by pull request gives a dated record of who agreed, using a control the repository already has. No plugin is needed, and it works the same for people and for every assistant.

### Keeping specs useful

- A full spec should be readable in ten minutes. If it is longer, split it.
- State the decision and what was weighed. Leave out how it changed.
- When the work is done, move lasting reasons to [[Decisions]]. The spec stays as the record of that change.

### Existing specs

Specs 0001 to 0003 already have requirements, design and tasks. Their open questions should be settled, and each should be approved, before more of it is built. Spec 0001 is the longest and should be split.

## Trial

Try the steps on one real change, using Spec Kit's commands with our file names or templates.

Adopt Spec Kit if it saves writing time and its files need little editing. Keep only the steps if it does not. Record either result in [[Decisions]].

## Open questions

- Can Spec Kit write `requirements.md` and `design.md`, or should we take its names, `spec.md` and `plan.md`?
- Which change should be the trial?
- Should a check on pull requests confirm that a large change links to an approved spec?

This comparison comes from each project's own files, read on 2026-12-31. None has been tried here yet.

## Sources

- [GitHub Spec Kit](https://github.com/github/spec-kit) and its [quickstart](https://github.github.io/spec-kit/quickstart.html)
- [AWS AI-DLC](https://github.com/awslabs/aidlc-workflows), its [workflow profiles](https://github.com/awslabs/aidlc-workflows/blob/main/docs/guide/workflow-profiles.md) and [phases](https://github.com/awslabs/aidlc-workflows/blob/main/docs/guide/04-phases-and-stages.md)
- [SpecForge method](https://pooyagolchian.com/method), its [repository](https://github.com/pooyagolchian/specforge) and [Copilot support](https://github.com/pooyagolchian/specforge/blob/main/docs/agents/copilot.md)
