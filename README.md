# Trellis

Monorepo for infrastructure stacks that deploy AI and developer services on AWS, including the AgentCore registries and MCP services used by Kiro and Amazon Quick. It holds the stacks and the supporting agents, skills, and team content in one repository so they are versioned together.

## Layout

| Directory | Contents | Owning team |
|---|---|---|
| [AgentRegistries](AgentRegistries) | CDK apps for the Kiro and Quick registries | `AgentRegistryDevs` |
| [AgentsSkills](AgentsSkills) | Agents (`agents/`, including the devops-content MCP server) and skills (`skills/`) | `AgentsSkillsDevs` |
| [quick-enterprise-configuration](quick-enterprise-configuration) | Customer-managed Quick service role limited to the Quick registry | `AgentRegistryDevs` |
| [kiro-enterprise-configuration](kiro-enterprise-configuration) | Kiro MCP allow-list and the CDN that serves it | `AgentRegistryDevs` |
| [kiro-usage-logging](kiro-usage-logging) | Destination S3 bucket and bucket policy for Kiro prompt logs and per-user activity reports | `AgentRegistryDevs` |
| [github-oidc-setup](github-oidc-setup) | GitHub OIDC provider and the workflow deploy roles (run once by an admin) | `AgentRegistryDevs` |
| [public-dns](public-dns) | Public Route 53 hosted zone for a domain (run once per domain by an admin) | `AgentRegistryDevs` |
| [garden](garden) | Trellis docs and research notes: an Obsidian vault (Markdown) served by the devops-content MCP server | `DevOpsDevs` |
| [site](site) | Builds `garden` into the public website, published by `publish-site.yml` | `DevOpsDevs` |

These began as separate repositories (`SmarterPrey/AgentRegistries`, `AgentsSkills`, `DevOps-Team-Content`) and were merged here with their history preserved. Those repositories are no longer the source of truth.

## How the pieces fit

```
garden  ──synced to S3──▶  AgentsSkills/agents/devops-content-mcp
                                          │ registered as a record in
                                          ▼
                      AgentRegistries/packages/kiro-agent-gateway   (CUSTOM_JWT, for Kiro)
                      AgentRegistries/packages/quick-agent-registry (AWS_IAM, for Amazon Quick)
                                          ▲
AgentsSkills  ──agents and skills published to──┘
```

- **Two registries** because consumers authenticate differently. Kiro connects through the registry's MCP endpoint with OAuth. Amazon Quick links one `AWS_IAM` registry in the same account and Region. `AuthorizerType` can't change after creation without replacing the registry.
- **`devops-content-mcp`** exposes the vault through three tools: `list_notes`, `read_note`, and `search_notes`. Deployed, it runs on AgentCore Runtime and reads notes from an S3 bucket; locally it reads `VAULT_DIR`.

## Getting started

```
git clone https://github.com/SmarterPrey/trellis.git
cd trellis/AgentRegistries
npm install
npm run build
npm run synth
```

## Deployment

One workflow, `deploy.yml`, deploys every CDK part. A part is any directory with a `deploy.json`. Each run goes through these steps in order:

1. **discover** lists the changed parts.
2. **assess** is the dependency gate (`assess.yml`). It installs every lockfile through Socket Firewall, fails on any known vulnerability of high or critical severity (`npm audit`), and reads the Socket app's checks on the commit. It has no AWS access, and nothing deploys unless it passes.
3. **tier 1** deploys the parts that others read outputs from; **tier 2** deploys the rest once tier 1 succeeds or has no selected parts.

Each part is deployed by the same reusable workflow, `pipeline.yml`, which has no step for a particular part. A part's `deploy.json` names its role variable and tier, and optional `scripts/pre-deploy.sh` and `scripts/post-deploy.sh` hold anything it needs around the deploy.

| Part | Tier | Role variable | Extras |
|---|---|---|---|
| `AgentRegistries` (Kiro and Quick stacks) | 1 | `REGISTRIES_DEPLOY_ROLE_ARN` | reads the devops-content endpoint before deploying |
| `kiro-enterprise-configuration` | 1 | `KIRO_CONFIG_DEPLOY_ROLE_ARN` | uploads `mcp-registry.json` after deploying; also deploys when `AgentRegistries/shared/remote-mcp-servers.json` changes |
| `kiro-usage-logging` | 1 | `USAGE_LOGGING_DEPLOY_ROLE_ARN` | |
| `AgentsSkills/skills-publisher` | 2 | `SKILLS_DEPLOY_ROLE_ARN` | also deploys when `AgentsSkills/skills/` changes |
| `quick-enterprise-configuration` | 2 | `QUICK_CONFIG_DEPLOY_ROLE_ARN` | |
| `AgentsSkills/agents/*` | 2 | `AGENTS_DEPLOY_ROLE_ARN` | arm64 image build; reads the Kiro sign-in pool before deploying |

The same gate runs on every pull request into `main` as the `assess` status, where it also reviews the packages and actions the pull request changes (GitHub dependency review). When it fails, fix the dependency in the same pull request; each push runs it again.

Pull requests also run `synth.yml`, which builds and synthesizes every CDK part without AWS access and reports as the `synth` status.

A second workflow, `sync-devops-content.yml`, copies `garden/**` Markdown to the devops-content S3 bucket (`CONTENT_SYNC_ROLE_ARN`).

A third, `publish-site.yml`, builds `garden/**` into a website and publishes it to GitHub Pages on every push to `main`. There is one site, not one per stage. See [site](site).

Nothing here uses a stored token or key: AWS access is by GitHub OIDC, and the Socket checks use its GitHub app and its keyless firewall.

### Stages and releases

There are two stages in the same account, and there is no long-lived `dev` branch.

- **Dev stage:** every push to `main` deploys the parts it changed. To try a branch before merging, run `deploy.yml` by hand with `stage` set to `dev`.
- **Production:** deploys only from a release tag that starts with `v`, on a commit that is in `main`, with a six-digit change request ID. It deploys the parts changed since the previous release tag.

To release, put the change request ID in the tag message and push the tag:

```
git tag -a v1.4.0 -m "Change-Request-ID: 123456"
git push origin v1.4.0
```

Or run `deploy.yml` by hand with `stage` set to `production`, the tag, and the ID. A run without a valid tag or ID stops before anything deploys. Each issue is covered by a change request through a label, `cr:<six digits>`, which only maintainers can set. A release is refused if any pull request merged since the previous release links no issue or links an issue without the release's change-request label. Before merge, `linked-issue` checks for an issue link; use `Closes #<number>` in the description. The ID is shown in the run summary of every job it deploys. The content sync workflow follows the same rule.

Dev stacks and exports are prefixed `dev-` (`dev-KiroAgentGatewayStack`, `dev-AgentRegistries-KiroRegistryArn`). Names that only allow letters, digits and underscores use `dev_` instead (`dev_kiro_agent_gateway`, `dev_devops_content_mcp`). Dev has its own content bucket. Deploy it in the same order as prod.

### Kiro registry sign-in (Cognito)

`KiroAgentGatewayStack` (`dev-` prefixed in dev) creates a Cognito user pool, a hosted sign-in domain, and a public app client (authorization code + PKCE). The registry's JWT authorizer accepts only access tokens issued to that client. Cognito can't do dynamic client registration, so each Kiro user is configured with the client ID rather than discovering it.

1. Deploy the stack and read its outputs: `RegistryMcpUrl`, `KiroClientId`, `SignInDomain`.
2. Add users: Cognito console > the `kiro-agent-gateway` pool > Users > Create user (self sign-up is off).
3. Point Kiro at the registry, using the client ID if your Kiro version supports a pre-registered OAuth client:

```json
{
  "mcpServers": {
    "agent-registry": {
      "type": "http",
      "url": "<RegistryMcpUrl>",
      "oauth": { "clientId": "<KiroClientId>", "callbackPort": 3334 }
    }
  }
}
```

If Kiro doesn't accept an `oauth` block, use the documented fallback: fetch an access token yourself and send it as `"headers": { "Authorization": "Bearer ${ACCESS_TOKEN}" }`.

The app client's callback URL defaults to `http://localhost:3334/oauth/callback`. Kiro's real callback isn't confirmed; if sign-in fails with a redirect mismatch, redeploy with `-c kiroOAuthCallbackUrls=<url>[,<url>]`.

The Quick registry is `AWS_IAM` and needs no sign-in setup.

### Enterprise configuration

Kiro and Quick enforce access differently, so there are two mechanisms:

- **Quick (IAM, enforced by AWS).** Quick links one `AWS_IAM` registry per account. `quick-enterprise-configuration` creates a customer-managed service role that can read only the Quick registry's records. Manual steps in the Quick admin console: choose this role as the account service role, then link `quick_agent_registry` under Manage account > Permissions > AWS Agent Registry. No API exists for either.
- **Kiro (allow-list, enforced by the client).** Kiro users sign in through the identity provider, so IAM doesn't apply to them. `mcp-registry.json` lists the MCP servers Kiro may use and is served over HTTPS. Manual step in the Kiro console: Settings > Q Developer tab, set MCP Registry URL to the stack's `AllowListUrl` output. Users can bypass client-side enforcement. `npm run validate` checks the file against the documented schema and that it covers every server in `AgentRegistries/shared/remote-mcp-servers.json`.

Neither blocks calls to other registries at the network level. An SCP denying `agent-registry:*` on other registries would, if the account is in AWS Organizations.

### Usage logging

`kiro-usage-logging` provisions the destination for Kiro's two enterprise usage-logging features and the bucket policy that lets Kiro write to it, nothing more. The bucket blocks public access, enforces TLS, is versioned, and expires objects after 365 days. Its policy grants the `q.amazonaws.com` service principal `s3:PutObject`, scoped by `aws:SourceAccount` (this account) and an `aws:SourceArn` on the `codewhisperer` service ARN, so only this account's Kiro/Q Developer backend can write. Policy shape follows the [Amazon Q Developer prompt-logging docs](https://docs.aws.amazon.com/amazonq/latest/qdeveloper-ug/q-admin-prompt-logging.html).

Two features, both delivering into this one bucket:

- **Prompt logging** — user prompts and Kiro's responses from the IDE and CLI, under the `PromptLogPrefix` output (`prompt-logs`, `dev-prompt-logs` in dev). Sensitive: full prompts and code land in the bucket.
- **Per-user activity reports** — daily aggregate CSV telemetry, delivered to the `UserReportPath` output (`<PromptLogPrefix>/AWSLogs/<accountId>/KiroLogs/user_report/<region>/`).

Enabling either is a manual console step with no API (same as the allow-list): in the Kiro console under enterprise monitoring, turn the feature on, point it at the `LogBucketName` output, and use the `PromptLogPrefix` output as the destination prefix for both features. Prompt logging can only be enabled from a standalone or management account; it is not supported for member accounts in an AWS Organization. If you enable SSE-KMS on the bucket, add the companion `kms:GenerateDataKey` grant for `q.amazonaws.com` documented in the same AWS page.

### AWS access for the workflows (GitHub OIDC)

The workflows sign in with short-lived GitHub OIDC tokens, so no AWS keys are stored in GitHub. `github-oidc-setup` creates the GitHub OIDC provider and 14 roles (7 workflows x `production`/`dev`). Each role trusts only `repo:SmarterPrey@135157929/trellis@1429268110:environment:<name>` (this repo's immutable OIDC subject; check yours with `gh api repos/SmarterPrey/trellis/actions/oidc/customization/sub` and override with `-c subjectPrefix=...`), so a dev run can't assume a production role. The roles deploy through the CDK bootstrap roles (`cdk-hnb659fds-*`), so they hold almost no permissions themselves; the content-sync and Kiro-config roles add scoped S3 access.

Run once, with an administrator session in the target account, in a Region where CDK is bootstrapped (us-east-1 here):

```
cd github-oidc-setup
npm install
npx cdk deploy                       # add -c repo=<owner>/<name> if the repo moves
```

Then create the two GitHub environments and set their variables from the stack outputs (`production-registries-arn` and so on). The role names are fixed (`github-<workflow>` for production, `github-dev-<workflow>` for dev), so the ARNs can be built from the account ID:

```
A=$(aws sts get-caller-identity --query Account --output text)
for env in production dev; do
  p=""; [ $env = dev ] && p="dev-"
  gh api -X PUT repos/SmarterPrey/trellis/environments/$env
  gh variable set AWS_REGION --env $env --body us-east-1
  for pair in REGISTRIES:registries SKILLS:skills AGENTS:agents QUICK_CONFIG:quick-config KIRO_CONFIG:kiro-config USAGE_LOGGING:usage-logging; do
    gh variable set ${pair%%:*}_DEPLOY_ROLE_ARN --env $env --body "arn:aws:iam::${A}:role/github-${p}${pair##*:}"
  done
  gh variable set CONTENT_SYNC_ROLE_ARN --env $env --body "arn:aws:iam::${A}:role/github-${p}content-sync"
done
```

Write `${A}` with braces: in zsh, `$A:role` is read as a history modifier and corrupts the ARN.

Protect the `production` environment (Settings > Environments): allow release tags and, if you want, require a reviewer. For `dev`, allow `main` and branches used for manual testing. Each GitHub environment name must match the role trust exactly.

### Setup

Create two GitHub environments, `production` and `dev`, and set `AWS_REGION` and the seven role variables in each (see above). Pushes to `main` select `dev`, release-tag refs select `production`, and manual runs from branches use `stage`; both environments use the same variable names. First-time order: registries, then the devops-content agent, then the content sync, then registries again (to add the devops-content record) and skills. The skills publisher imports the registry ARNs, and the registries read the agent's endpoint from its stack output.

## Working in this repo

Open a pull request against `main`. A change that spans directories lands as one commit.

Dependencies are checked twice by Socket. Its GitHub app comments on any pull request that changes a `package.json` or `package-lock.json`, and every workflow installs through Socket Firewall (`sfw npm ci`), which stops the run if a package is confirmed malware. Before any deploy, the `assess` job does the same for the whole repository. The app applies Socket's Comprehensive security policy, set in the Socket dashboard. Socket does not open pull requests on its own yet.

A scheduled Claude Code task runs `.github/scripts/update-deps.sh` every Monday and opens one pull request with the result, for a person to review and merge. You can also run the script yourself. It updates every lockfile within the ranges in `package.json`, skips releases less than a week old, builds and synthesizes each part, and lists the major versions and GitHub Actions to update by hand. The task keeps the one-week wait, so when GitHub raises a security alert that cannot wait, run the script with `MIN_AGE_DAYS=0` for that directory.

### Sprints, issues and change requests

Work is planned in a GitHub Project and traced through issues.

- **Sprints** are an iteration field named `Sprint` on the project: two weeks each, the first starting 2026-12-23. Each sprint is named `Sprint MM-DD-YY` after its start date, for example `Sprint 12-23-26`. Later sprints follow the same cadence and are renamed to this format when they are created. Put an issue in a sprint by setting its `Sprint` value; a view filtered on `sprint:@current` always shows the sprint in progress, and `@next` the one being planned.
- **At the end of a sprint**, whoever closes it runs `.github/scripts/sprint.sh rollover`. Unassigned unfinished issues move to the next sprint with a comment. Assigned ones stay until their assignee runs `.github/scripts/sprint.sh update`, which requires a status update, posts it on the issue, and then moves it. Every issue that moves is labelled `carried-over`. The script runs under your own sign-in (`gh auth refresh -s project` once); add `--dry-run` to see what it would do.
- **Milestones are not used for sprints.** They are free for grouping what went into a release.
- **Branches** are short-lived and start from `main`. Branches are named `<github-handle>/<short-description>`, in lower case with hyphens, for example `<handle>/naming-conventions`. The prefix is the handle of whoever owns the branch.
- **Issues** are the unit of work. Every pull request into `main` links one with `Closes #<number>`, and the `linked-issue` check fails a pull request that links none.
- **Change requests** cover issues. A maintainer labels the issue `cr:<six digits>`, and a production release is refused unless every issue behind it carries the label for the release's change request (see Stages and releases).

Sprint data lives on the project, not on the issue, and workflows cannot read it. Anything a workflow must check, such as the change request, is recorded on the issue.

## For coding agents

This repository is maintained with Claude Code. The rules it follows here are in [AGENTS.md](AGENTS.md), which [CLAUDE.md](CLAUDE.md) imports so that Claude Code loads them in every session.

## Ownership and review

There is no CODEOWNERS file. Anyone with write access can change any directory, and review is by convention: ask the owning team (see the Layout table) to review changes to their directory.

## Status

- Production and the `dev` stage are both deployed in us-east-1: `github-oidc-setup`, both registries, the skills publisher, the devops-content agent, both enterprise configurations, and usage logging. The GitHub MCP server is deployed to `dev` only. A merge to `main` deploys the dev stage only; production needs a release tag and a change request ID. The GitHub environments have no protection rules yet, so that rule is enforced by the workflow, not by GitHub.
- Kiro connects to the Kiro registry.
- The `my-codereview` skill is published as a record in both registries, but Kiro can't connect to it yet.
- The devops-content MCP server is deployed and registered, with JWT auth from the Kiro registry's Cognito pool, but it hasn't been tested from Kiro.
- Two console steps have no API and stay manual: linking the registry and choosing the service role in Quick, and setting the allow-list URL in Kiro.
- `AgentsSkills/agents/example-agent` is a placeholder.
