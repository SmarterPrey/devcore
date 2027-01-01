# 0003 README and agent instructions: design

Status: Draft (2026-12-23)

## Four kinds of document

| Document | Reader's question | Written as |
|---|---|---|
| Root `README.md` | What is this, and how do I start? | Explanation |
| Unit `README.md` | How do I build, configure, deploy, and reuse this one thing? | Reference |
| `AGENTS.md` and the two tool files | What must I do and not do here? | Rules |
| `specs/NNNN-*/` | Why is it this way, and what is changing? | Decision record |
| GitHub issue | What is still to do, and which commits did it? | Checklist and trail |

A sentence that fits two rows is written in the one further down this table and linked from the other. Rules win over explanation because a rule that drifts causes damage, and an explanation that drifts only confuses.

## The root README

Seven sections after an untitled opening. The limits are ceilings; shorter is better.

| Section | Holds | Limit |
|---|---|---|
| Opening (no heading) | Two or three sentences: what it does, who it is for, the two or three things you can take from it | 8 lines |
| What's here | One table: directory, what it holds, where to start reading | 15 lines |
| Quick start | Prerequisites in one line, the commands to build and synthesize one unit, and what success looks like | 20 lines |
| How it fits together | The one diagram, then the three or four facts that must stay true | 25 lines |
| Working here | The commands every unit shares, what runs on a push, which branch deploys to which stage, where tests go, and a link to the spec process | 25 lines |
| Reuse a unit | How to copy one directory into your own repository, linking to the unit's own instructions | 12 lines |
| For coding agents | Two lines naming `AGENTS.md` and the tool files | 5 lines |
| License | One line | 2 lines |

### What leaves the README

The paths are those after spec 0001's restructure. Until then each README is in the part's present directory. How deployment, releases, sprints and the dependency gate work is in `garden/`, and the root README links to it.

| Today | Goes to |
|---|---|
| Registry sign-in setup | `infra/registries/README.md` |
| Enterprise configuration for each client | `infra/quick-enterprise-config/README.md` and `infra/kiro-enterprise-config/README.md` |
| Usage logging | `infra/kiro-usage-logging/README.md` |
| Workflow identity setup | `infra/github-oidc/README.md` |
| The per-workflow deployment table | Each unit README's last section; the root keeps only the branch-to-stage rule |
| Ownership and review | Removed (0001 R9) |
| Status | Removed. A status list goes stale silently; the specs' task lists and the workflow results are the status. |

Every unit shares three script names today (`check`, `synth`, `deploy`), which is what makes a single short commands table in "Working here" possible. Keeping those names uniform across units is a rule in `AGENTS.md`.

## Where each checklist topic lives

| Topic | Home |
|---|---|
| What it does, users, capabilities | README opening |
| Architecture summary, components, data flow, invariants | README "How it fits together"; depth in the spec that decided it |
| Links and badges | README opening, under R1.6 |
| Prerequisites, setup commands, verifying setup | README "Quick start" for the repository; unit README for a unit |
| Environment variables, secrets, configuration, local versus deployed behaviour | Unit README "Inputs". The naming convention for parameters is stated once, in the root README's "Working here". |
| Directory responsibilities, entry points | README "What's here" |
| Configuration locations, generated versus tracked files | `AGENTS.md` (these are rules about what not to edit) |
| Install, build, lint, test commands | README "Working here" for the shared ones; unit README for the rest |
| Branch conventions, checks on push | README "Working here" |
| Local debugging | Unit README "Commands" |
| Coding conventions, boundaries, areas not to modify, secret handling and the no-stored-credentials rule (spec 0001, R10), review expectations, definition of done | `AGENTS.md` |
| Test categories and where tests live | README "Working here", one or two lines |
| What to run before finishing | `AGENTS.md` |
| External integrations | Unit README "Prerequisites" |
| Environments, CI/CD, release | README "Working here" (the rule); unit README (the specifics) |
| Rollback, observability, health checks, failure modes | Unit README, when a real procedure exists |
| Troubleshooting, diagnostic commands, known limitations | Unit README, under R3.3 |
| Pull request expectations, review process | README "Working here" until a contributing guide exists |
| Database migrations, API conventions, feature flags, issue templates, changelog, accessibility standards | Do not apply yet. Absent until they do. |

## Agent instructions

### One source, two deliveries

The rules live in `AGENTS.md` at the repository root. It is the name most coding tools have converged on, so other tools that look for it pick it up without anything being added for them.

| Tool | File | How it gets the rules |
|---|---|---|
| Claude Code | `CLAUDE.md` | Imports the source with `@AGENTS.md`. Claude-only lines follow. |
| GitHub Copilot | `.github/copilot-instructions.md` | Generated copy. Copilot's agent features read `AGENTS.md` directly, but not every Copilot feature does, and this file has no import syntax. |

A script, `.github/scripts/sync-agent-instructions.sh`, writes the generated file from `AGENTS.md` and adds the first-line notice. The documentation check runs it and fails if the result differs from what is committed.

Tool-only lines are expected to be rare. None is known now.

### What `AGENTS.md` contains

Eight short groups, in the order an agent needs them. Each line is a rule with, at most, a link to its reason.

1. **Start here.** Read the root README for the map. Read the unit's README before touching the unit. Check `specs/` for a spec covering the work.
2. **Before changing anything.** Find the GitHub issue for the work, or open one. Work inside one unit per change. If the work is not covered by a spec and is larger than a fix, write the spec first and link it from the issue.
3. **Boundaries.** No source path leaves its unit. Units share no code. Keep the three shared script names. Do not rename stacks, exports, roles, or workflow files.
4. **Never commit.** Identifying values (0001 R9). Cryptographic code or TLS settings (0002). Generated output: synthesized templates, context caches, build directories. Editor state.
5. **Verify.** In each unit touched: install, run `check`, run `synth`, run its tests. Run the repository checks. For infrastructure, compare against the dev stage and report the difference.
6. **Stop and ask.** Before deploying to production, merging to the main branch, changing an identity trust policy, deleting a stack or a bucket, or creating anything that bills monthly.
7. **Done means.** Checks pass; the document that owns any changed command, path, input, or rule is updated; the spec's tasks and the issue's checklist are ticked; the summary says what was verified and what was not.
8. **Issues.** Open an issue for anything you recommend and do not implement in the same session, before the session ends. Name the issue in every commit that works on it (`Refs #12`), and close it from the pull request (`Closes #12`). Search for an existing issue before opening one.

## Issues

Recommendations made while working are easy to lose: they sit in a conversation that ends. An issue is where one goes so it is still there next week.

**What an issue holds.** Three parts, in this order: why the work matters; what to do, as a checklist; how to tell it is done. Plus a link to the spec, when one covers the work. The issue for tuning Socket is the model.

**How issues and specs divide the work.** A spec records a decision and its reasons, and changes only when the decision does. An issue tracks the doing. Small work has an issue and no spec. Large work has both, and each links the other.

**How an issue documents its commits.** GitHub lists every commit and pull request that mentions an issue on the issue's own page. So the rule is only to mention it: `Refs #12` in the body of each commit, and `Closes #12` in the pull request that finishes the work. Nothing is copied by hand.

**What does not need an issue.** A fix made in the session it was found, a typo, a dependency bump opened by a bot.

## The voice

A few habits do most of the work:

- Open each document with what the thing is, in words a newcomer would use.
- Write "run", "copy", "set". Not "can be run", not "users may wish to".
- Show the command, then say what it does in a clause, not a paragraph.
- Use a table for things with the same shape and prose for everything else. A list of one-line bullets is usually a paragraph that was not written.
- Cut any sentence that would be true of every repository.
- Say what does not work. A known limitation stated plainly earns more trust than its absence.

## The check

`.github/scripts/check-docs.sh`, run by `.github/workflows/docs.yml` on every push and pull request into `main`, and usable before a commit.

- **Size:** line and heading limits for the root README and `AGENTS.md`.
- **Empty headings:** a heading followed by the end of the file or by a heading at the same or a higher level. A heading followed directly by its own subheading is fine.
- **Placeholder phrases:** a short list ("to do", "coming soon", "not applicable", and similar) outside code blocks.
- **Links:** every relative link in a tracked Markdown file resolves.
- **Commands:** every `npm run` name in the root README exists as a script in at least one unit.
- **Sync:** the generated tool file matches the source.

It cannot judge whether a page is enjoyable. That is what review is for; the check keeps the page from decaying between reviews.

## Risks

- **Limits invite cramming.** A line limit can be met with long lines. The limit is a prompt to move content, and review should treat a dense page as over the limit.
- **Generated files get edited by hand.** The first-line notice and the sync check catch it.
- **A tool changes what it reads.** The source file is tool-neutral, so only a thin delivery file changes.
- **Deleting the status section loses information.** Anything still true in it moves to the unit it describes before the section goes.

## Decisions

Made on 2026-12-23:

- **`AGENTS.md` is the source.** `CLAUDE.md` could have served, since Copilot can read a root `CLAUDE.md` as agent instructions, and that would have saved one file. `AGENTS.md` was chosen because visitors to a public repository bring tools that look for that name.
- **Specs stay in `specs/` at the root.** The location reads better for visitors and is not tied to one tool.
- **Claude Code and GitHub Copilot are the primary coding tools.** Instructions are delivered to those two and to nothing else.
- **No tool-specific directories beyond those two.** The repository adds no `.kiro/` directory, steering files, or other files in a third tool's own format. This reverses an earlier draft that kept Kiro's directory. Kiro remains a product this repository deploys configuration for; it is not a tool the repository is shaped around.

## Open questions

1. **The line limits.** 150 and 80 are judgments. Adjust after the first rewrite shows what fits.

## Sources

Tool documentation consulted on 2026-12-23:

- Claude Code documentation, "Memory": importing files into `CLAUDE.md` and sharing `AGENTS.md` across tools.
- GitHub Copilot documentation, "Adding repository custom instructions": the repository-wide file, path-specific files, and the agent instruction files Copilot recognizes.
