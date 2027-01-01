---
type: platform
updated: 2027-01-01
tags: [platform, mcp, registry]
---

# Agentic infrastructure overview

The infrastructure gives coding assistants a governed way to reach tools and team knowledge. A team decides which MCP servers and skills are approved, publishes them in a registry, and points its assistants at that registry.

## The parts

| Part | What it does |
|---|---|
| Kiro registry | Lists the MCP servers and skills approved for Kiro. People sign in through a Cognito user pool. |
| Amazon Quick registry | The same catalog for Amazon Quick. |
| devops-content MCP server | Serves this vault's notes through three tools: list, read and search. |
| GitHub MCP server | Gives assistants access to GitHub through the registry's sign-in. |
| Skills publisher | Publishes each skill in the repository as a registry record. |
| Kiro enterprise configuration | Hosts the allow-list of MCP servers that Kiro may use. |
| Quick enterprise configuration | The equivalent settings for Amazon Quick. |
| Kiro usage logging | A bucket that receives Kiro's prompt logs and activity reports. |
| GitHub OIDC setup | The trust between GitHub and AWS that lets workflows deploy without stored keys. |
| Public DNS | The Route 53 zone for a public domain. |

Registries for Copilot and Claude are planned and not built yet.

## How the parts fit

1. Notes are written in this vault and synced to an S3 bucket.
2. The devops-content MCP server reads the bucket and runs on AgentCore Runtime.
3. The registries publish that server, the GitHub server, three remote servers and the skills as records.
4. An assistant connects to its registry, signs in, and can then use what the registry lists.

## Stages

Everything the pipeline deploys exists twice in one AWS account: a dev stage, whose names start with `dev-`, and production. An administrator deploys GitHub OIDC setup and public DNS by hand, once. See [[Deployment pipeline]] for how a change moves from one to the other.

## Principles

- **No stored credentials.** Nothing uses an API token or key. See [[Decisions]].
- **Reusable units.** Each part is a directory that can be copied into another team's repository and deployed there.
- **Nothing identifying.** No account numbers or names are committed.
