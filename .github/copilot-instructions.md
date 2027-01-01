<!-- Generated from AGENTS.md by .github/scripts/sync-agent-instructions.sh. Edit AGENTS.md, not this file. -->

# Agent instructions

Rules for coding agents working in this repository. The [README](../README.md) explains the project; the [specs](../specs) explain the reasons.

## Start here

- Read the root README for the map, and a directory's own README before changing that directory.
- Check `specs/` for a spec that covers the work, and follow it. A spec marked Draft may describe a layout that does not exist yet, so confirm paths before using them.

## Before changing anything

- Find the GitHub issue for the work, or open one.
- Branch from `main` as `<github-handle>/<short-description>`, in lower case with hyphens. There is no `dev` branch. Never push to `main`.
- Change one deployable part (a directory with a `deploy.json`) at a time, unless the issue needs more.
- If the work is larger than a fix and no spec covers it, write the spec first and link it from the issue.

## Boundaries

- Do not add source paths or shared code that cross from one part to another.
- Do not rename stacks, CloudFormation exports, roles, or workflow files. Other parts and the AWS trust policies refer to them by name.
- Do not add a step for one part to `pipeline.yml`. Use that part's `deploy.json`, `scripts/pre-deploy.sh`, or `scripts/post-deploy.sh`.
- Do not adopt anything that needs a stored token, key, or password. Use only GitHub Apps, identity federation, or OIDC ([spec 0001](../specs/0001-repo-restructure/requirements.md), R10).
- Keep the script names `check`, `synth` and `deploy` the same in every part.
- Do not add files for coding tools other than Claude Code and GitHub Copilot.

## Never commit

- Identifying values: account numbers, resource ARNs or URLs, email addresses, names of people or organizations, or local paths that include a username. Use placeholders such as `<ACCOUNT_ID>` (spec 0001, R9). Some existing files still contain these; do not add more.
- Session transcripts, prompt logs, or raw command output.
- Generated output (`cdk.out/`, `cdk.context.json`, build directories) or per-user editor state.

The same limits apply to issues, pull requests, comments, and commit messages, including their titles. They are public, and GitHub keeps earlier versions after an edit.

- Leave out details that identify the owner's environment even when they can be looked up elsewhere: domain names, DNS records and name servers, and which providers the owner uses for DNS, email, or payments. Collected in one place, they help an attacker.
- Use placeholders such as `<DOMAIN>` from the first draft, even when the request names the real value. Give real values only in the conversation.
- Products that the work is about, such as AWS or GitHub, may be named.

## Verify

- In each part you touched, run `npm ci`, then `npm run check` (`npm run build` in `AgentRegistries`), then `npm run synth`.
- Also run `npm run validate` in `kiro-enterprise-configuration` if you changed its `mcp-registry.json` or `AgentRegistries/shared/remote-mcp-servers.json`.
- Also run `go test ./...` in `AgentsSkills/agents/github-mcp-server/container` if you changed it.
- Also run `.github/scripts/check-docs.sh` if you changed a Markdown file.
- After editing this file, run `.github/scripts/sync-agent-instructions.sh`. Never edit `.github/copilot-instructions.md` by hand.
- If a check fails or cannot run, say so. Do not report the work as verified.

## Stop and ask

Ask before you:

- merge to `main`, which deploys the changed parts to the dev stage
- push a `v*` tag or deploy to production; a maintainer supplies the change request ID
- change an identity trust policy
- delete a stack or a bucket
- create anything that bills monthly

## Record decisions

- Put the reason for a decision where the next reader will look: the spec if one covers it, otherwise the issue or pull request. A conversation is not a record.
- In specs and `garden/` notes, state the decision and what was considered. Leave out the history of how it changed.
- Before the session ends, open an issue for each change you recommended and did not make. Search first, and update an issue that already covers it.
- Write each issue as why it matters, a checklist of what to do, and how to tell it is done.

## Done means

- The checks above pass.
- Each document that describes a command, path, input, or rule you changed is updated in the same pull request. Details of one part go in that part's README, not the root README.
- Each commit names its issue (`Refs #<number>`), and the pull request that finishes the work closes it (`Closes #<number>`).
- The spec's tasks and the issue's checklist are ticked.
- Your summary says what was verified and what was not.
