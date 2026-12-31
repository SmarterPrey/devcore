---
type: practice
updated: 2026-12-31
tags: [practice, github-actions, comparison, security, supply-chain]
---

# GitHub Actions Protection Options

A comparison of ways to find weak workflows and stop malicious actions. It adds to the checks described in [[Dependency gate]].

**In short:** use GitHub's own controls to block, and zizmor to report. None of the free options below needs a stored token.

## Comparison

| Option | What it does | Where it runs | Reports or blocks | Free for a public repository? |
|---|---|---|---|---|
| **Workflow lockfiles** | Pins every action to a commit, including actions used by other actions | A file in the repository | Blocks, when a policy requires it | No charge found |
| **Allowed-actions setting** | Limits which actions can run, and can require pinning | GitHub settings | Blocks | Available on this repository |
| **CodeQL** | Finds unsafe code in workflows | GitHub | Reports | In use |
| **Dependency review** | Checks actions a pull request adds or changes | Pull request | Blocks | In use |
| **zizmor** | Finds unpinned, known-vulnerable and lookalike actions, and unsafe workflow code | Pull request or a laptop | Reports. Blocks as a required check | Yes, open source |
| **Harden-Runner** | Watches a job's network traffic | Inside each job | Both | Yes, on GitHub-hosted runners |
| **OpenSSF Scorecard** | Scores the repository's security practices | Scheduled workflow | Reports | Yes, open source |
| **Chainguard Actions** | Supplies hardened copies of common actions | Replaces the action in the workflow | Replaces the source | No. The free plan leaves it out |

## What pinning does and does not do

- A tag such as `@v7` can be moved to different code. A full commit hash cannot.
- A hash does not prove who wrote the code. An attacker can place a commit in a fork and make it look like part of the original project. Lockfiles help, because the commit must be on a branch of the original repository.
- Dependabot does not send alerts for actions pinned to a hash. zizmor can check for known-vulnerable actions instead.

## Recommended order

1. Adopt workflow lockfiles, then require them.
2. Limit the repository to the actions it uses.
3. Add zizmor as a pull request check.
4. Add Harden-Runner in audit mode to the jobs that deploy, then block unknown destinations once normal traffic is known.

## Open questions

- `socketdev/action` follows its main branch by decision, recorded in [[Decisions]]. How should it be handled if pinning or lockfiles are required?
- Does the update script support lockfiles and pinned hashes?

## Sources

- GitHub: [workflow lockfiles](https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles), [controlling workflow execution](https://docs.github.com/en/actions/how-tos/administer/control-workflow-execution), [secure use](https://docs.github.com/en/actions/reference/security/secure-use)
- [zizmor audits](https://docs.zizmor.sh/audits/), [Harden-Runner](https://github.com/step-security/harden-runner), [Scorecard action](https://github.com/ossf/scorecard-action), [Chainguard pricing](https://www.chainguard.dev/pricing)
- [How pinning was bypassed](https://thehackernews.com/2026/11/hackers-found-way-around-github-sha.html)
