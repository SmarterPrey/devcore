# 0001 Repo restructure: requirements

Status: Draft (2026-12-23)

## Why

The top level of this repo still mirrors the three repositories it was merged from (`AgentRegistries`, `AgentsSkills`, `DevOps-Team-Content`) plus four CDK apps added beside them. A reader has to know that history to find anything: MCP servers live under `AgentsSkills/agents`, the skills publisher sits next to the skills it publishes, and the research notes are in a folder named for a team.

The repo is being repositioned as a public catalog and digital garden: skills, MCP servers (production and reference), the infrastructure that runs them, security work, research notes, and a website over all of it. This spec regroups the top level by kind of thing so each of those has an obvious home, and makes each directory a unit someone can copy into their own repository and deploy. It moves code and loosens the ties between directories; it does not change what is deployed. It also removes every value that identifies an account, organization, or person from the tree, and adds a check that keeps them out.

## Requirements

### R1. Top level grouped by kind

As a visitor, I want the top-level directories to name what they hold, so I can find a skill, a server, or a note without reading the history.

- R1.1 The top level contains `specs/`, `skills/`, `agents/`, `mcp-servers/`, `infra/`, `security/`, `garden/`, `site/`, and `.github/`, and no directory named for a source repository or a team.
- R1.2 Directory names are lowercase kebab-case.
- R1.3 Every CDK app that is not an MCP server lives under `infra/`.
- R1.4 Every MCP server lives in its own directory under `mcp-servers/`, with its infrastructure code beside its source.
- R1.5 Each new top-level directory has a README stating what belongs in it.

### R2. History preserved

As a maintainer, I want file history to survive the move.

- R2.1 Files are moved with `git mv`, in a commit that contains only moves.
- R2.2 `git log --follow` on a moved file shows its commits from before the move.

### R3. Deployments unaffected

As the operator of the dev stage, I want the restructure to change nothing in AWS beyond what a source edit forces.

- R3.1 Stack names, CloudFormation export names, IAM role names, GitHub variable names, and workflow file names do not change.
- R3.2 Every CDK app builds and synthesizes from its new location.
- R3.3 `cdk diff` against the dev stage shows no changes for every stack except `dev-DevopsContentMcpStack`, where a new container image is the only change (its source has one edited path).
- R3.4 Each workflow triggers on changes to its app's new path and on nothing it did not trigger on before.
- R3.5 The content sync writes the same object keys to the content bucket as before.

### R4. Local development still works

- R4.1 The devops-content server, started with `npm run dev`, reads `garden/`.
- R4.2 The Kiro allow-list validation (`npm run validate`) passes from the new location.
- R4.3 The skills publisher finds `skills/*/SKILL.md`.

### R5. Specs have a home and a shape

As a contributor, I want to know where a spec goes and what it contains.

- R5.1 `specs/README.md` describes the process: one numbered folder per spec, holding `requirements.md`, `design.md`, and `tasks.md`.
- R5.2 `specs/_template/` holds a blank copy of the three files.

### R6. Tests have a documented home

- R6.1 Tests for one app live in that app's directory (`infra/<app>/test/`, `mcp-servers/<name>/test/`).
- R6.2 Tests that span apps live in `tests/e2e/`; security evaluations live in `security/evals/`.
- R6.3 The convention is written in the root README. No tests exist today, and this spec does not add any.

### R7. Documentation matches the layout

- R7.1 The root README's layout table, diagram, getting-started commands, and deployment table use the new paths.
- R7.2 No tracked file outside `specs/` refers to an old top-level path, except CloudFormation export names (see design).

### R8. Each directory is a reusable unit

As someone who found one thing here that I want, I want to copy its directory into my own repository and deploy it from my own workflows, without taking the rest of this repo.

A unit is one directory directly under `skills/`, `mcp-servers/`, `agents/`, or `infra/`.

- R8.1 A unit copied on its own into an empty directory installs, builds, and (for CDK apps) synthesizes, given the inputs its README lists.
- R8.2 No source file in a unit resolves a path outside the unit. Where a unit needs a sibling directory, the location is configuration: CDK context, an environment variable, or a script argument.
- R8.3 A value that today comes from another stack's CloudFormation export can instead be supplied as CDK context. When it is not supplied, the unit imports the export as it does today.
- R8.4 This repository's name, organization, and identifiers appear nowhere in a unit, in source or in committed configuration. They are supplied at deploy time (R9).
- R8.5 Units share no code with each other. Small duplication (for example the stage-prefix helper) is accepted.
- R8.6 Each unit has a README covering what it deploys, prerequisites, inputs, commands, the permissions its deploy role needs, and a workflow to copy. Each `package.json` declares its license.
- R8.7 Deployment steps live in one reusable workflow that contains no step specific to one unit. A unit declares what it needs in its own directory: a small configuration file, its `package.json` scripts, and optional scripts run before and after the deploy.

### R9. No identifying values in the repository

As the owner of a public repository, I want no committed file to identify my accounts, organization, or people, so that publishing reveals nothing and anyone adopting a unit supplies their own values.

- R9.1 No tracked file contains any of these:
  - an AWS account number, or an ARN, URL, bucket name, or pool or client ID that embeds one or names a deployed resource
  - a GitHub organization, user, or repository name or numeric ID
  - the name of an organization, team, or person
  - an email address
  - a local filesystem path that includes a username
  - a credential of any kind
- R9.2 This covers source, configuration, workflows, READMEs, specs, and garden notes. Third-party products and vendors that a note or a unit is about are subject matter, not identifiers.
- R9.3 Every such value reaches code from a store outside the repository: GitHub Actions secrets, AWS Systems Manager Parameter Store, or AWS Secrets Manager. Code refers to it by parameter or secret name, and the name itself identifies nothing.
- R9.4 Values resolved at deploy time are never written back into tracked files. `cdk.context.json` and `cdk.out/` are ignored everywhere.
- R9.5 Workflow run logs do not reveal them. Anything that embeds the account number is held as a secret so it is masked.
- R9.6 Documentation uses fixed placeholders (`<ACCOUNT_ID>`, `<ORG>/<REPO>`, `example.com`) or commands that derive the value.
- R9.7 A check runs on every push and pull request and fails when R9.1 is violated. The same check can run locally before a commit. Its list of specific names to reject is itself held outside the repository.
- R9.8 Per-user editor state is not tracked: Obsidian workspace state and plugin settings files.
- R9.9 Issues, pull requests, comments, and commit messages follow R9.1. They, and tracked files, also leave out the owner's domain names, DNS records, and the providers of the owner's DNS, email, and payments, even where these can be looked up elsewhere.

### R10. No stored credentials

As the owner of this project, I want nothing in it to depend on an API token or key, so that there is no long-lived secret to leak, rotate, or hand to someone adopting a unit.

This is a design principle: it applies to every spec and every unit, not only to this restructure.

- R10.1 No implementation uses an API token, API key, personal access token, cloud access key, password, or client secret. That covers code, workflows, scripts, and anything a unit needs at run time.
- R10.2 One system proves its identity to another in one of three ways only: a GitHub App installation, identity federation, or OIDC.
- R10.3 Credentials a platform issues for a single run and never stores are the product of those three and are allowed: the workflow's own `GITHUB_TOKEN`, and the AWS role session a workflow gets by OIDC.
- R10.4 A tool or service that works only with a stored token or key is not adopted. Where it has a keyless form, only that form is used.
- R10.5 The stores named in R9.3 hold identifiers and configuration. They never hold a credential.
- R10.6 Any proposal in a spec or an issue states how each new integration authenticates. One that needs a token or key is rejected or redesigned before work starts.

## Out of scope

Each of these is a separate decision or a separate spec.

- Renaming the repository.
- Making the repository public, and cleaning what is already in git history (earlier versions of files, commit messages, author names and addresses), which must come first. R9 covers the current tree and everything committed from here on.
- Rewriting the README's positioning for a public audience. Removing names from it is in scope (R9).
- Renaming folders inside the vault (`Product Catalog`, `Excalidraw`).
- Building the website, the catalog metadata files, or any tests.
- Publishing units as packages (npm, container images, a template repository).
- Post-quantum readiness (runtime version floors, a cryptography inventory, signing). Proposed as spec 0002.
