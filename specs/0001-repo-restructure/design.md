# 0001 Repo restructure: design

Status: Draft (2026-12-23)

## Target layout

```
.
├── README.md  LICENSE  .gitignore
├── specs/
│   ├── README.md
│   ├── _template/
│   └── 0001-repo-restructure/
├── skills/
│   └── my-codereview/
├── agents/
│   └── example-agent/          # placeholder
├── mcp-servers/
│   ├── devops-content/
│   └── github/
├── infra/
│   ├── registries/             # npm workspace: packages/, shared/
│   ├── skills-publisher/
│   ├── github-oidc/
│   ├── kiro-enterprise-config/
│   ├── kiro-usage-logging/
│   └── quick-enterprise-config/
├── security/                   # README only for now
├── garden/                     # the Obsidian vault
├── site/                       # README only for now
└── .github/workflows/
```

Each directory one level below `skills/`, `mcp-servers/`, `agents/`, and `infra/` is a **unit**: it has its own `package.json`, lockfile, and README, and can be copied out whole. `infra/registries` is one unit containing two CDK apps that share `shared/`.

## Move map

| From | To |
|---|---|
| `AgentRegistries/` | `infra/registries/` |
| `AgentsSkills/skills/` | `skills/` |
| `AgentsSkills/skills-publisher/` | `infra/skills-publisher/` |
| `AgentsSkills/agents/devops-content-mcp/` | `mcp-servers/devops-content/` |
| `AgentsSkills/agents/github-mcp-server/` | `mcp-servers/github/` |
| `AgentsSkills/agents/example-agent/` | `agents/example-agent/` |
| `github-oidc-setup/` | `infra/github-oidc/` |
| `kiro-enterprise-configuration/` | `infra/kiro-enterprise-config/` |
| `kiro-usage-logging/` | `infra/kiro-usage-logging/` |
| `quick-enterprise-configuration/` | `infra/quick-enterprise-config/` |
| `DevOps-Team-Content/` | `garden/` |

Removed, not moved:

- `AgentRegistries/LICENSE` and `AgentsSkills/LICENSE`: identical to the root `LICENSE`.
- `AgentsSkills/README.md`: its content is split between `skills/README.md` and `mcp-servers/README.md`.
- `AgentsSkills/.gitignore`: any rule still needed moves into the units it applied to.

`AgentRegistries/README.md` moves with its directory. Per-app `.gitignore` files move with their apps.

## Ties between units today

Six things stop a directory from being copied out and used alone. The restructure would break three of them anyway (the hardcoded paths), so this spec removes them instead of repointing them.

| Unit | Tie today | After |
|---|---|---|
| `mcp-servers/devops-content` | `src/vault.ts` falls back to a hardcoded path to the vault | Requires `VAULT_DIR` or `VAULT_BUCKET`. This repo's `npm run dev` script sets `VAULT_DIR=../../garden`. |
| `infra/skills-publisher` | `lib/stack.ts` reads a hardcoded path to the skills | Reads the `skillsDir` context key. This repo's `cdk.json` sets it to `../../skills`. |
| `infra/skills-publisher` | Imports both registry ARNs from CloudFormation exports | Uses `kiroRegistryArn` and `quickRegistryArn` context when given; otherwise imports as today. |
| `infra/quick-enterprise-config` | Imports the Quick registry ARN from an export | Uses `quickRegistryArn` context when given; otherwise imports as today. |
| `infra/kiro-enterprise-config` | `scripts/validate.ts` reads a hardcoded path into the registries unit | Takes the server list's path as an argument. This repo's `validate` script passes `../registries/shared/remote-mcp-servers.json`. |
| `infra/github-oidc` | `bin/app.ts` defaults `repo` and `subjectPrefix` to this repository | Both are read from Parameter Store at deploy time; the unit holds only the parameter names. |

The rule behind every row: a relative path to a sibling goes in a configuration file (`cdk.json`, a `package.json` script), where someone adopting the unit expects to edit it. A value that identifies this repository or its account goes in no file at all; see Identifying values.

Paths that stay inside one unit need no change: the registries workspace (`packages/*`, `../../shared`), each server's `DockerImageAsset` directory, and every `cdk.json` app command.

One further tie is in `AgentsSkills/agents/devops-content-mcp/scripts/pre-deploy.sh`: it looks up a Cognito pool to build JWT arguments for the devops-content server. See Workflows.

## Workflows

The six CDK workflows repeated the same steps: check out, set up Node, assume the role, install, check, deploy with the stage. That repetition is what someone adopting a unit would have to reconstruct. Two files replace them (built ahead of the restructure, under issue #16).

### `deploy.yml`

The only workflow with deploy triggers. It runs on every push to `main`, which deploys the dev stage; on a release tag, which deploys production; and by hand for one unit or all of them. Four jobs:

| Job | What it does |
|---|---|
| `discover` | Finds every directory with a `deploy.json` and selects those the push changed |
| `assess` | Checks dependencies for the whole repository, with no AWS access; nothing deploys unless it passes |
| `tier1` | Deploys the selected units that other units read outputs from |
| `tier2` | Deploys the rest, after tier 1 succeeds or has no selected units |

A change to the two workflow files alone selects no unit.

### `pipeline.yml`

A reusable workflow (`workflow_call`) that deploys one unit. It uses the caller's `environment` input to select the GitHub environment and stage, signs in to AWS by OIDC, installs through Socket Firewall, runs the unit's `build`, `check`, and `validate` scripts where they exist, then its `deploy` script. It contains no step that belongs to one unit.

### What a unit provides

| In the unit | Purpose |
|---|---|
| `deploy.json` | `roleVariable` (name of the variable holding the deploy role ARN), `tier`, `arm64` (adds QEMU, Buildx, and the public ECR login that AgentCore images need), `watch` (paths outside the unit that also trigger it) |
| `package.json` scripts | `deploy` is required; `build`, `check`, `validate` are optional |
| `scripts/pre-deploy.sh` | Optional. What it prints is appended to the CDK arguments |
| `scripts/post-deploy.sh` | Optional. Runs after the deploy; what it prints goes to the run summary |

The restructure moves these files with their unit and changes nothing else about them. `sync-devops-content.yml` is not a CDK deploy and stays a separate workflow.

### What an adopter does

Copy the unit's directory, then either copy `pipeline.yml` or call it from this repository by reference, passing the unit's path and role variable. Each unit's README ends with the caller job to paste, about ten lines.

## Identifying values

### What is in the tree today

A scan of tracked files (excluding lockfiles and vendored plugin code) found:

- **License files (three):** the copyright line names an organization.
- **Root README:** the organization and repository name in a clone URL, a `gh api` command, and a sentence about the source repositories; the OIDC subject, which includes the organization name and two GitHub numeric IDs; team names on seven lines.
- **`github-oidc` app entry point:** the repository name and the OIDC subject as default values.
- **Vault editor state:** two Obsidian plugin settings files are tracked. Every credential field in them is empty in the current tree.
- **Not found:** AWS account numbers, ARNs with an account, email addresses, or credentials.

`cdk.context.json` is not ignored anywhere, so a CDK lookup could write account-specific values into a file that then gets committed. History has not been scanned.

### Where each value lives

| Value | Today | After |
|---|---|---|
| Deploy role ARNs (one per workflow per environment) | GitHub environment variables | GitHub environment secrets, same names, so the account number is masked in logs |
| AWS Region | GitHub variable | Unchanged; a Region identifies nothing |
| AWS account number | Never literal; `CDK_DEFAULT_ACCOUNT` and `this.account` | Unchanged |
| Repository name and OIDC subject prefix | Defaults in `github-oidc` source | Two Parameter Store parameters, written once by the admin and resolved by CloudFormation at deploy time |
| Registry ARNs | CloudFormation exports | Unchanged; resolved inside the account |
| JWT discovery URL and client IDs | Looked up by the workflow at deploy time | Unchanged, moved to the unit's `pre-deploy.sh` |
| Credentials a server needs at run time | None in the tree | Secrets Manager; the unit takes the secret's name as context and reads the value at run time |
| Copyright holder | Organization name in `LICENSE` | Open question 6 |

Parameter and secret names follow `/<project>/<stage>/<unit>/<name>`. `<project>` is a context key with a neutral default, so the names identify nothing.

Parameter Store values are read with a CloudFormation parameter of SSM type, not a synth-time lookup, so the value never appears in a synthesized file or in `cdk.context.json`.

### Documentation

- The clone command and `gh api` commands use `<ORG>/<REPO>` or derive the value (`gh repo view --json nameWithOwner`).
- The OIDC subject is shown by shape, with placeholders for the IDs.
- The team-ownership column and the sentence naming the source repositories are removed.
- Specs follow the same rule: they describe an identifier by kind and location and never quote it.

### The check

`security/scan-identifiers.sh`, run by a new `identifier-scan.yml` workflow on every push and pull request, and usable as a pre-commit hook.

- **Generic patterns**, committed in `security/identifier-patterns.txt`: 12-digit numbers, ARNs with an account field, AWS key and pool ID shapes, email addresses, home-directory paths.
- **Credential detection:** an off-the-shelf secret scanner run by the same script.
- **Specific names**, which cannot be committed without defeating the purpose: read from a GitHub secret in CI and from an environment variable or ignored file locally.
- **Allow-list**, committed: the placeholders in R9.6 and the documentation example account number.

Pull requests from forks do not receive secrets, so they get the generic patterns only; the name list runs when the branch is pushed here.

### What this cannot cover

- **The repository's own address.** Its owner and name are visible to anyone who can see it.
- **Git history.** Earlier versions of every file, and the author name and address on each commit, stay in history. Five distinct author identities appear there. Removing them means rewriting or restarting history, which is the going-public spec's decision.
- **Future commit metadata.** Author and co-author lines come from the committer's git configuration, not from the tree.
- **Past workflow logs.** Runs from before role ARNs became secrets may show the account number until the logs expire or are deleted.

## Credentials (R10)

No part of the project holds a token or key. How each connection authenticates today:

| Connection | Method |
|---|---|
| Workflows to AWS | OIDC: a short-lived role session, one role per environment |
| Workflows to GitHub | The run's own `GITHUB_TOKEN`, issued by GitHub for that run |
| Socket policy checks on pull requests | Socket's GitHub App |
| Socket malware blocking at install | Socket Firewall Free, which needs no account |
| Code scanning | CodeQL, GitHub-native |
| People to the Kiro registry | Cognito sign-in (authorization code with PKCE, public client, no client secret) |

Ruled out by R10.4, with the keyless route taken instead:

- **Socket CLI (`socket ci`)** needs an API token. The assessment job uses the firewall and reads the GitHub App's checks instead.
- **Snyk** has no OIDC or GitHub App route for CI scans. Image and infrastructure scanning use AWS-native services reached through the OIDC role.

The identifier check (R9.7) also rejects credential patterns, which covers R10.1 for committed files. Secret stores in GitHub and AWS are reviewed by hand when a unit is added: they should hold nothing but identifiers.

## Unit README

Every unit README uses the same sections in the same order, so the catalog on the site can be generated from them later. A section with nothing to say is left out (see 0003):

1. What it is and what it deploys
2. Prerequisites (other stacks, bootstrap, accounts)
3. Inputs: context keys, environment variables, script arguments
4. Commands: install, build, synth, deploy, run locally
5. Deploy-role permissions beyond the CDK bootstrap roles, and the parameters and secrets the unit expects to exist
6. Use it in your own repository: the caller job

Seven of the nine units have no README today. Each `package.json` gains `"license": "MIT"`.

## What does not change, and why

- **Stack names and export names.** They are set in code, not derived from directories. The exports `AgentRegistries-KiroRegistryArn` and `AgentRegistries-QuickRegistryArn` keep their names even though the directory is gone: renaming an export that another stack imports requires a two-step deploy, and the name is not visible to readers of the repo.
- **Templates.** Each context key added above falls back to today's behaviour, and this repo does not set the registry ARN keys, so the synthesized templates are the same.
- **IAM roles and GitHub variables.** `infra/github-oidc` names roles by workflow id (`github-agents`, and so on) and its trust policy checks the repository's OIDC subject and the GitHub environment. Neither depends on a directory or a workflow file name. Role names and the trust policy's resolved values stay the same.
- **Content bucket keys.** The sync copies the vault's contents to the bucket root. Moving the vault changes no key, provided folders inside it keep their names.

## Expected infrastructure diff

Two:

- `DevopsContentMcpStack` gets a new container image, because `vault.ts` is inside the image's build context. The deployed server behaves the same, since it reads from S3.
- `GithubOidcStack` changes form: its trust policies reference a parameter where they held a literal. The resolved policy is identical. An admin deploys this stack by hand, after writing the two parameters.

Everything else should show no diff. `cdk diff` per app against dev confirms this before anything is pushed.

## Tests

No tests exist today; the only automated check is `npm run validate` in the Kiro enterprise configuration.

Convention going forward:

- **Per unit:** `test/` inside the unit, run by its `npm test` and by the reusable workflow before deploy. Tests travel with the unit when it is copied out.
- **Across units:** `tests/e2e/`, created when the first such test is written.
- **Security evaluations:** `security/evals/`, beside the threat models they exercise.

This spec documents the convention. It verifies itself by build, synth, `cdk diff`, and a copy-out check: each unit is copied alone to a directory outside the repo and must install, build, and synthesize there.

## Rollout

The repository is trunk-based: `main` is the only long-lived branch. A merge to `main` deploys the changed units to the dev stage, and production changes only when a release tag with a change request is pushed.

1. Each of the four commits below is its own short-lived branch from `main` and its own pull request, linked to this spec's issue.
2. Commit 1: moves and deletions only. Commit 2: configuration-driven paths, README, scaffolding. Commit 3: unit READMEs and the remaining reuse work (the single workflow and unit scripts already exist, from issue #16). Commit 4: identifying values removed and the check added.
3. Verify locally (see tasks) before opening each pull request.
4. Merge commits 1 and 2. Every unit's path changes, so all seven deploy to the dev stage in one run. The skills publisher imports registry exports that already exist there, so ordering does not matter for this run.
5. Confirm the run succeeded and changed nothing beyond the one expected image.
6. Merge commit 3 and confirm every unit deploys to the dev stage the same way.
7. Create the secrets and parameters, then merge commit 4; an admin redeploys `GithubOidcStack`.
8. Release to production with a tag and change request once the dev stage is confirmed. The moves change every unit's path, so the first release after them deploys every unit.

Splitting step 4 from step 6 means a failure points at either the move or the remaining reuse work, not both.

## Risks

- **All seven workflows run together.** Expected and harmless if the diffs are empty; the local `cdk diff` is the guard.
- **Environment secrets in a called workflow.** The deploy role ARNs become environment-level secrets. The reusable workflow sets the environment on its own job and reads the value by name; confirm on the dev stage that a secret resolves the way the variable does today. A role ARN is an identifier, not a credential, so holding it as a secret is within R10.
- **Account number in logs.** CDK prints stack ARNs during deploy. GitHub masks a secret's exact value, not the account number inside it, so also enable the credentials action's account-masking option and read one dev-stage deploy log to confirm nothing shows.
- **The name list is a secret that names things.** Anyone who can read repository secrets can read it; that is the same audience that already knows the names.
- **In-flight branches conflict.** Three open branches (a dependency bump, a security review, and one opened by Dependabot) touch old paths. Merge or rebase them first; close the Dependabot pull request and let it reopen against the new path.
- **Obsidian reopens the vault as new.** Obsidian tracks vaults by folder path, so `garden/` must be opened once as a vault. Settings travel with `.obsidian/`.
- **Obsidian Git plugin.** The vault still sits one level below the repo root after the move, so no setting should need to change; confirm by committing a note from Obsidian.

## Open questions

1. **What does a push to `main` do today?** Answered: a push to `main` deploys the dev stage only. Production is deployed, and changes only on a release tag with a change request, so merging the restructure cannot reach production by accident.
2. **Rename folders inside the vault?** `Product Catalog` to `research` and `Excalidraw` to `diagrams` would read better on a public site, but it changes bucket keys, the Excalidraw plugin's folder settings, and the example path in two tool descriptions (`mcp-servers/devops-content/src/server.ts` and `infra/registries/shared/remote-mcp-servers.ts`), which changes registry records. Proposed: defer to the garden spec.
3. **Keep `agents/` with only a placeholder in it?** Proposed: yes, so the layout is complete and `deploy-agents.yml` already covers it.
4. **A license file in every unit?** A copied unit leaves the root `LICENSE` behind. Proposed: the `license` field plus a license line in each README, not nine copies of the file.
5. **Repository name.** Independent of this spec. A rename does not break the OIDC trust (the subject uses GitHub's immutable form), and after this spec the only thing to update is the repository-name parameter in Parameter Store.
6. **Copyright holder in `LICENSE`.** A license needs a holder, and today it is an organization name. Options: keep it as the one accepted exception, or change it to a neutral form such as "the project contributors". This is a legal choice for the owner; the check's allow-list follows whichever is chosen.
7. **Role ARNs: secrets or Parameter Store?** Proposed: GitHub environment secrets, because the workflow needs the ARN before it has any AWS credentials to read Parameter Store with.
