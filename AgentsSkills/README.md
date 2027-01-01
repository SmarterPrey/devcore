# AgentsSkills

Agents and skills, published through the registries in [AgentRegistries](../AgentRegistries).

| Path | Purpose |
|---|---|
| [agents/devops-content-mcp](agents/devops-content-mcp) | MCP server over the notes in `garden` |
| [agents/github-mcp-server](agents/github-mcp-server) | GitHub's official MCP server, hosted on AgentCore Runtime |
| [skills](skills) | One directory for each skill, holding a `SKILL.md` |
| [skills-publisher](skills-publisher) | Publishes each skill as a record in both registries |

Each agent is its own CDK app and deploys on its own. `agents/example-agent` is an empty example that deploys nothing.
