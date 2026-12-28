---
type: practice
updated: 2026-12-23
tags: [practice, security, supply-chain]
---

# Dependency gate

The gate is one workflow, `assess`, that decides whether the repository's dependencies are safe enough to merge or deploy. It runs on every pull request into `main` and again before every deploy, to the dev stage and to production.

## What fails it

| Check | Covers | How |
|---|---|---|
| Confirmed malware | Every lockfile | Socket Firewall, at install time |
| High or critical vulnerabilities | Every lockfile, in full, including transitive packages | `npm audit` |
| High or critical vulnerabilities a pull request introduces | Packages and the actions named in workflows | GitHub dependency review |
| Security policy | Pull requests that change a manifest or lockfile | The Socket GitHub app |

Medium and low findings are reported and do not block.

## Fixing a failure

The run summary lists each blocking package, whether it is direct or transitive, and the fix:

- **Lockfile refresh.** The direct dependency already allows a fixed version; run `npm audit fix` and commit the lockfile.
- **Update a direct dependency.** The summary names which one and to what version.
- **No fixed release.** Add an `overrides` entry or replace the package.

Push the fix to the same pull request and the gate runs again.

## What it does not cover

- Actions are checked only when a pull request changes them.
- Obsidian plugins in this vault are vendored files, not packages, so nothing scans them.
- Go modules are not covered by the free firewall.

## No keys

Every check is keyless or uses the run's own token. A scanner that needs a stored API token is not used. See [[Decisions]].
