---
type: platform
updated: 2027-01-01
tags: [platform, pipeline, github-actions]
---

# Deployment pipeline

One workflow deploys every part of the infrastructure, so every part is built, checked and released the same way.

## Units

A unit is a directory with a `deploy.json` file. That file names the deploy role, the tier, whether the unit builds an arm64 container image, and any paths outside the unit that should also trigger it. Anything a unit needs around its deploy lives in the unit, as `scripts/pre-deploy.sh` and `scripts/post-deploy.sh`.

Adding a new part to the platform means adding a directory with a `deploy.json`. The pipeline finds it; no workflow is edited.

## The run

| Step | What happens |
|---|---|
| discover | Decides the stage and lists the units that changed |
| assess | The [[Dependency gate]]. Nothing deploys unless it passes |
| tier 1 | Deploys units that other units read outputs from |
| tier 2 | Deploys the rest, after tier 1 succeeds or has no selected units |

Each unit is deployed by the same reusable workflow, which has no step that belongs to one unit.

## What triggers it

- **A merge to `main`** deploys the changed units to the dev stage.
- **A release tag** deploys to production the units changed since the previous release. See [[Releasing to production]].
- **A manual run** uses the selected stage: `dev` for branch testing, or `production` with a release tag and change request ID.

## Access

Each deploy job gets short-lived AWS credentials through OIDC. The dependency gate has no AWS access at all. No job reads a stored credential.

Run logs are public, so deploy output hides resource names, URLs and ARNs before it is printed. To see a real value, open the stack's outputs in CloudFormation. The account number is kept as a GitHub secret, `AWS_ACCOUNT_ID`, only because GitHub hides a secret's value wherever it appears in a log.

## The vault

The notes in this vault are synced by a second, smaller workflow that follows the same stage and release rules.
