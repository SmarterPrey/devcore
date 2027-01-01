# quick-enterprise-configuration

Creates the service role that Amazon Quick uses to read its agent registry. The role can read only that registry's records, so AWS itself stops Quick from reading any other registry in the account.

## Prerequisites

Deploy the Quick registry in [AgentRegistries](../AgentRegistries) first, in the same account and Region. This stack imports its `AgentRegistries-QuickRegistryArn` export.

## Inputs

`-c stage=dev` deploys a separate stack prefixed `dev-` that points at the dev registry.

## Commands

```sh
npm ci
npm run check
npm run synth
```

## Turn it on

No API exists for these steps. In the Quick admin console:

1. Choose the role in the `ServiceRoleArn` output as the account's service role.
2. Under Manage account > Permissions > AWS Agent Registry, link `quick_agent_registry`.

Quick links one `AWS_IAM` registry per account.

## Deploy role

Role variable: `QUICK_CONFIG_DEPLOY_ROLE_ARN`. It needs nothing beyond the CDK bootstrap roles.
