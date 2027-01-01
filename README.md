# Trellis

Trellis is a working example of how a DevOps team can run the infrastructure behind its AI assistants from one repository. It deploys approved MCP servers, agents and skills to AWS, lists them in registries that Kiro and Amazon Quick read, and keeps the team's notes where both people and assistants can find them.

Use it to see how the parts fit together, or copy one part into your own repository.

## What's here

| Directory | What it holds |
|---|---|
| [AgentRegistries](AgentRegistries) | The two registries: one for Kiro, one for Amazon Quick |
| [AgentsSkills](AgentsSkills) | MCP servers, skills, and the app that publishes skills to the registries |
| [kiro-enterprise-configuration](kiro-enterprise-configuration) | The list of MCP servers Kiro may use |
| [quick-enterprise-configuration](quick-enterprise-configuration) | The role that limits Amazon Quick to its own registry |
| [kiro-usage-logging](kiro-usage-logging) | The bucket for Kiro's prompt logs and activity reports |
| [github-oidc-setup](github-oidc-setup) | Sign-in from GitHub workflows to AWS, without stored keys |
| [public-dns](public-dns) | The DNS zone for a public domain |
| [garden](garden) | The team's notes, as an Obsidian vault. Start with [Welcome](garden/Welcome.md) |
| [site](site) | Builds the notes into a public website |
| [security](security) | Scans of the infrastructure and container images |
| [specs](specs) | Why things are the way they are, and what is planned |

## Quick start

You need git and Node.js 22. You do not need an AWS account to build a part. From a clone of this repository:

```sh
cd kiro-usage-logging
npm ci
npm run check
npm run synth
```

The last command prints a CloudFormation template that describes an S3 bucket and its policy. Nothing is deployed.

## How it fits together

```mermaid
flowchart LR
  garden[Notes in garden] -->|synced to S3| content[devops-content MCP server]
  content --> kiro[Kiro registry]
  content --> quick[Quick registry]
  github[GitHub MCP server] --> kiro
  github --> quick
  skills[Skills] --> kiro
  skills --> quick
  kiro --> kirouser[Kiro]
  quick --> quickuser[Amazon Quick]
```

- **Two registries**, because Kiro signs people in with OAuth and Amazon Quick uses IAM. A registry supports only one.
- **No stored credentials.** Workflows reach AWS through OIDC, and nothing uses an API token or key.
- **Two stages in one account.** Names in the dev stage start with `dev-`.
- **Parts share no code.** One part uses another only through its stack outputs and exports.

## Working here

Every CDK part has the same scripts:

| Command | What it does |
|---|---|
| `npm ci` | Installs the exact versions in the lockfile |
| `npm run check` | Checks types. In `AgentRegistries`, use `npm run build` |
| `npm run synth` | Builds the CloudFormation template |

1. Start from an issue, and branch from `main` as `<github-handle>/<short-description>`.
2. Open a pull request with `Closes #<number>` in its description. Checks cover the linked issue, dependencies, every part's build, the infrastructure's security, and the documents.
3. Merge. The parts you changed deploy to the dev stage.

Production deploys only from a release tag with a change request ID. A change larger than a fix starts with a spec in [specs](specs).

The notes explain each step: [branches and pull requests](garden/Practices/Trunk-based%20development.md), [issues and sprints](garden/Practices/Issues,%20sprints%20and%20change%20requests.md), [dependency checks](garden/Practices/Dependency%20gate.md), [the deployment pipeline](garden/Platform/Deployment%20pipeline.md) and [releases](garden/Practices/Releasing%20to%20production.md).

## Reuse a part

Copy the part's directory into your repository and follow its README. Each part has its own `package.json` and lockfile. The Kiro allow-list and the skills publisher also read files from a neighboring directory, which their READMEs name.

To deploy it the way this repository does, also copy [pipeline.yml](.github/workflows/pipeline.yml) and set up sign-in with [github-oidc-setup](github-oidc-setup).

## For coding agents

Follow [AGENTS.md](AGENTS.md). Claude Code loads it through [CLAUDE.md](CLAUDE.md), and GitHub Copilot through [a generated copy](.github/copilot-instructions.md).

## License

[MIT](LICENSE)
