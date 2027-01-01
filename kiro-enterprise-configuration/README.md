# kiro-enterprise-configuration

Publishes the list of MCP servers that Kiro may use. The stack creates a private S3 bucket behind CloudFront, and the deploy uploads `mcp-registry.json` to it.

Kiro enforces the list on the client, so a user can bypass it. IAM cannot enforce it, because Kiro users sign in through the identity provider. Nothing here blocks network calls to other registries. In an AWS Organization, an SCP that denies `agent-registry:*` on other registries would.

## Inputs

| Input | Effect |
|---|---|
| `mcp-registry.json` | The allowed servers. It must cover every server in [remote-mcp-servers.json](../AgentRegistries/shared/remote-mcp-servers.json) |
| `-c stage=dev` | Deploys a separate stack prefixed `dev-` |

## Commands

```sh
npm ci
npm run check
npm run validate    # checks the list against its schema and the registries' servers
npm run synth
```

`scripts/post-deploy.sh` uploads the list and refreshes CloudFront after each deploy. A change to the registries' server list also deploys this part.

## Turn it on

No API exists for this step. In the Kiro console, open Settings > Q Developer, turn MCP on, and set **MCP Registry URL** to the stack's `AllowListUrl` output.

## Deploy role

Role variable: `KIRO_CONFIG_DEPLOY_ROLE_ARN`. Beyond the CDK bootstrap roles, it can write to the configuration bucket and create CloudFront invalidations.
