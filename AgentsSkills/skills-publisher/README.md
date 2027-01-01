# skills-publisher

Publishes each skill in [skills](../skills) as a `SKILL` record in both registries. To add a skill, create `skills/<name>/SKILL.md` with a `description:` line. No code changes.

Kiro cannot connect to skill records yet, so a published skill is listed but not usable from Kiro.

## Prerequisites

Deploy both registries in [AgentRegistries](../../AgentRegistries) first. This stack imports their `AgentRegistries-KiroRegistryArn` and `AgentRegistries-QuickRegistryArn` exports.

## Inputs

`-c stage=dev` deploys a separate stack prefixed `dev-` that publishes to the dev registries.

## Commands

```sh
npm ci
npm run check
npm run synth
```

A change under `AgentsSkills/skills/` also deploys this part.

## Deploy role

Role variable: `SKILLS_DEPLOY_ROLE_ARN`. It needs nothing beyond the CDK bootstrap roles.
