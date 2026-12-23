# 0001 Repo restructure: tasks

Status: Draft (2026-12-23)

Tracking issue: #10

Requirement numbers refer to `requirements.md`.

## Before starting

- [x] 1. Answer open question 1 (what a push to `main` does today): it deploys the dev stage only.
- [ ] 2. Merge or rebase the two open working branches; close the open Dependabot pull request.
- [ ] 3. Commit or discard the uncommitted change to the vault's Obsidian plugin settings.
- [ ] 4. Create a short-lived branch from `main` for each commit below; each gets its own pull request linked to this spec's issue.

## Commit 1: moves only (R1, R2)

- [ ] 5. `git mv` each row of the move map in `design.md`.
- [ ] 6. Delete `AgentRegistries/LICENSE`, `AgentsSkills/LICENSE`, `AgentsSkills/README.md`, and `AgentsSkills/.gitignore` (after copying any still-needed ignore rules into the units).
- [ ] 7. Confirm no old top-level directory remains, then commit.
- [ ] 8. Check `git log --follow` on one file from each moved directory (R2.2).

## Commit 2: configuration-driven paths, workflows repointed, docs

- [ ] 9. `mcp-servers/devops-content`: remove the fallback path from `vault.ts`; fail with a clear message when neither `VAULT_DIR` nor `VAULT_BUCKET` is set; set `VAULT_DIR` in the `dev` script (R4.1, R8.2).
- [ ] 10. `infra/skills-publisher`: read `skillsDir` from context and set it in `cdk.json` (R4.3, R8.2).
- [ ] 11. `infra/kiro-enterprise-config`: make `validate.ts` take the server list path as an argument and pass it from the `validate` script (R4.2, R8.2).
- [ ] 12. Update comments that name old paths.
- [ ] 13. Update `paths`, working directories, and `cache-dependency-path` in the six CDK workflows, and the glob and matrix in `deploy-agents.yml` (R3.4).
- [ ] 14. Update the sync workflow to sync `garden` (R3.5).
- [ ] 15. Write `specs/README.md` and `specs/_template/` (R5).
- [ ] 16. Write READMEs for `skills/`, `mcp-servers/`, `agents/`, `infra/`, `security/`, and `site/` (R1.5).
- [ ] 17. Update the root README: layout table, diagram, getting started, deployment table, the test convention, and how to reuse a unit (R6.3, R7.1).
- [ ] 18. Search tracked files for each old top-level name; the only hits allowed outside `specs/` are the two `AgentRegistries-*` export names (R7.2).

## Verify commits 1 and 2

- [ ] 19. In each unit: `npm ci`, build, and `cdk synth` (R3.2).
- [ ] 20. `npm run validate` in `infra/kiro-enterprise-config` (R4.2).
- [ ] 21. `npm run dev` in `mcp-servers/devops-content` and list notes (R4.1).
- [ ] 22. `cdk diff -c stage=dev` for every stack; only `dev-DevopsContentMcpStack` may differ, and only by its image (R3.3).
- [ ] 23. Dry-run the sync command against the dev bucket (`--dryrun`); it should report nothing to upload or delete (R3.5).
- [ ] 24. Merge the pull request and watch all seven units deploy to the dev stage.
- [ ] 25. Open `garden/` as a vault in Obsidian and commit a note through the git plugin.

## Commit 3: reusable units (R8)

- [ ] 26. `infra/skills-publisher` and `infra/quick-enterprise-config`: accept registry ARNs as context, falling back to the import (R8.3).
- [ ] 27. Replace the six CDK workflows with `deploy.yml` and `pipeline.yml`, each unit declaring itself in a `deploy.json` (R8.7). Done ahead of the restructure under issue #16; here, only confirm it still holds after the moves.
- [ ] 28. Keep each unit's lookups and follow-up steps in its own `scripts/pre-deploy.sh` and `scripts/post-deploy.sh` (R8.7). Also done under issue #16.
- [ ] 29. Update the `deploy.json` `watch` paths that point outside a unit to the new layout (R8.7).
- [ ] 30. Write a README for each unit using the six sections in `design.md`; add the `license` field to each `package.json` (R8.6).
- [ ] 31. Search each unit's source for `../` paths that leave the unit and for this repository's name; none may remain (R8.2, R8.4).

## Verify commit 3

- [ ] 32. Copy-out check: copy each unit alone to a directory outside the repo, then `npm ci`, build, and `cdk synth` using only the inputs its README lists (R8.1).
- [ ] 33. `cdk diff -c stage=dev` for every stack shows no changes (R3.3).
- [ ] 34. Merge the pull request; run the deploy workflow by hand for all units on the dev stage and confirm each deploys as before.

## Commit 4: no identifying values (R9)

- [ ] 35. Decide open questions 6 (copyright holder) and 7 (where role ARNs live).
- [ ] 36. Create the role ARN secrets in both GitHub environments; switch the reusable workflow from variables to secrets and turn on account masking (R9.3, R9.5).
- [ ] 37. `infra/github-oidc`: read the repository name and subject prefix from Parameter Store through CloudFormation parameters; remove both defaults from source (R8.4, R9.1).
- [ ] 38. Root README: replace the clone URL and `gh` commands with placeholders or derived values, show the OIDC subject by shape, remove team names and the sentence naming the source repositories (R9.6).
- [ ] 39. Apply the decision on the license files.
- [ ] 40. Ignore `cdk.context.json` and `cdk.out/` in the root `.gitignore` (R9.4).
- [ ] 41. Stop tracking Obsidian workspace state and plugin settings files; ignore them in `garden/.gitignore` (R9.8).
- [ ] 42. Write `security/scan-identifiers.sh`, the pattern file, and the allow-list; add `identifier-scan.yml`; store the name list as a secret (R9.7).
- [ ] 43. Document the pre-commit hook and the parameter naming convention in the root README.
- [ ] 43a. State the no-stored-credentials principle (R10) in the root README and in `AGENTS.md`; confirm the GitHub secret lists and the AWS secret stores hold no credential.

## Verify commit 4

- [ ] 44. The scan passes on the whole tree with the name list loaded, and fails when a test file containing an account number is added (R9.7).
- [ ] 45. An admin writes the two parameters and deploys `GithubOidcStack`; the change set alters only how the trust policy value is supplied.
- [ ] 46. Read one dev-stage deploy log for the account number (R9.5).
- [ ] 47. Delete the old role ARN variables from both GitHub environments.

## Finish

- [ ] 48. Release to production with a tag and change request once the dev stage is confirmed.
- [ ] 49. Mark this spec Done.
