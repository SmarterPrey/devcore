# devops-content-mcp

An MCP server that lets assistants read the notes in [garden](../../../garden). It has three tools: `list_notes`, `read_note` and `search_notes`.

Deployed, it runs on Amazon Bedrock AgentCore Runtime and reads the notes from an S3 bucket that `sync-devops-content.yml` keeps up to date. Locally, it reads a folder. It has not been tested from Kiro yet.

## Prerequisites

Docker, to build the arm64 image when you deploy.

## Inputs

| Input | Effect |
|---|---|
| `VAULT_DIR` | Folder of notes to read when running locally |
| `VAULT_BUCKET`, `VAULT_PREFIX` | Read from S3 instead. The stack sets the bucket |
| `VAULT_CACHE_TTL_MS` | How long notes from S3 are cached. 60 seconds by default |
| `-c stage=dev` | Deploys a separate stack prefixed `dev-` |
| `-c jwtDiscoveryUrl=... -c jwtAllowedClients=...` | Callers sign in with a token from this issuer. Without both, callers use IAM and need `bedrock-agentcore:InvokeAgentRuntime` |

`scripts/pre-deploy.sh` reads the two sign-in values from the Kiro registry's stack.

## Commands

```sh
npm ci
npm run build
npm run check
npm run synth
npm run dev                    # serves http://localhost:8000/mcp from ../../../garden
node dist/server.js --stdio    # for a local client that uses stdio
```

## Deploy role

Role variable: `AGENTS_DEPLOY_ROLE_ARN`, shared by the agents. Beyond the CDK bootstrap roles, it can sign in to the public ECR registry to pull base images.
