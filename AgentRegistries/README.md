# AgentRegistries

Two AgentCore registries that list the MCP servers and skills approved for use. There are two because their consumers sign in differently, and a registry's sign-in type cannot change without replacing it.

| Path | Registry | Sign-in |
|---|---|---|
| `packages/kiro-agent-gateway` | Used by Kiro | `CUSTOM_JWT`, through a Cognito user pool the stack creates |
| `packages/quick-agent-registry` | Linked to Amazon Quick, in the same account and Region | `AWS_IAM` |

`shared/remote-mcp-servers.ts` adds the same MCP records to both: GitHub, Wiz, Microsoft Learn and [devops-content](../AgentsSkills/agents/devops-content-mcp).

## Inputs

| Context | Effect |
|---|---|
| `-c stage=dev` | Deploys separate stacks prefixed `dev-`. Registry names use `dev_`, because they allow only letters, digits and underscores |
| `-c devopsContentMcpUrl=...` | Endpoint of the devops-content server. Without it, that record is left out |
| `-c kiroOAuthCallbackUrls=<url>[,<url>]` | Where the browser returns after sign-in. Default: `http://localhost:3334/oauth/callback` |

`scripts/pre-deploy.sh` reads the devops-content endpoint from that server's stack. On a first deploy the server does not exist yet, so deploy the registries, then the server, then the registries again.

## Commands

```sh
npm ci
npm run build
npm run synth
```

## Connect Kiro

1. Read the `RegistryMcpUrl` and `KiroClientId` outputs of `KiroAgentGatewayStack`.
2. Add each user in the Cognito console, in the `kiro-agent-gateway` pool. Users cannot sign themselves up.
3. Add the registry to Kiro's MCP configuration:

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

Cognito cannot register clients by itself, so each user needs the client ID. If your version of Kiro does not accept an `oauth` block, fetch an access token yourself and send it as `"headers": { "Authorization": "Bearer ${ACCESS_TOKEN}" }`.

Kiro's real callback address is not confirmed. If sign-in fails with a redirect mismatch, deploy again with the address it used in `kiroOAuthCallbackUrls`.

To connect Amazon Quick, see [quick-enterprise-configuration](../quick-enterprise-configuration).

## Used by other parts

Each stack exports its registry's ARN, as `AgentRegistries-KiroRegistryArn` and `AgentRegistries-QuickRegistryArn`. The skills publisher and the Quick configuration import them.

## Deploy role

Role variable: `REGISTRIES_DEPLOY_ROLE_ARN`. It needs nothing beyond the CDK bootstrap roles.
