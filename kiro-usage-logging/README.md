# kiro-usage-logging

Creates the S3 bucket that receives Kiro's usage logs, and the bucket policy that lets Kiro write to it. Two Kiro features deliver here:

- **Prompt logging:** users' prompts and Kiro's responses, from the IDE and the command line. **This is sensitive.** Full prompts and code land in the bucket.
- **Per-user activity reports:** a daily CSV of usage for each user.

The bucket blocks public access, requires TLS, keeps versions, and deletes objects after 365 days. Only this account's Kiro service can write to it. The policy follows the [Amazon Q Developer prompt-logging documentation](https://docs.aws.amazon.com/amazonq/latest/qdeveloper-ug/q-admin-prompt-logging.html).

## Inputs

`-c stage=dev` deploys a separate stack prefixed `dev-`, with its own bucket and log prefix.

## Commands

```sh
npm ci
npm run check
npm run synth
```

## Turn it on

No API exists for this step. In the Kiro console, under enterprise monitoring, turn on each feature you want. Set the bucket to the `LogBucketName` output, and use the `PromptLogPrefix` output as the prefix for both. Activity reports arrive at the `UserReportPath` output.

- Prompt logging works only from a standalone or management account, not from a member account of an AWS Organization.
- If you encrypt the bucket with a KMS key, also give `q.amazonaws.com` the `kms:GenerateDataKey` permission described in the same AWS page.

## Deploy role

Role variable: `USAGE_LOGGING_DEPLOY_ROLE_ARN`. It needs nothing beyond the CDK bootstrap roles.
