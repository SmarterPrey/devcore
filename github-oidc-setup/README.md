# github-oidc-setup

Lets this repository's workflows sign in to AWS without stored keys. It creates GitHub's OIDC provider, and one role for each of seven workflows in each of two GitHub environments: `production` and `dev`. An eighth role, for the image scan, exists only in `dev`.

Each role trusts one environment of one repository, so a dev run cannot assume a production role. The roles deploy through the CDK bootstrap roles and hold few permissions of their own.

An administrator deploys this by hand, once. The pipeline does not deploy it.

## Prerequisites

An administrator session in the target account, in a Region where CDK is bootstrapped.

## Inputs

| Context | Effect |
|---|---|
| `-c repo=<ORG>/<REPO>` | The repository to trust |
| `-c subjectPrefix=...` | The start of the repository's OIDC subject. Renaming the repository changes it, so deploy trust for the new name first |

Read your repository's subject setting with `gh api repos/<ORG>/<REPO>/actions/oidc/customization/sub`.

## Commands

```sh
npm ci
npm run check
npm run synth
npm run deploy -- -c repo=<ORG>/<REPO> -c subjectPrefix=<SUBJECT_PREFIX>
```

## Connect GitHub

Create the two environments and set their variables. Role names are fixed: `github-<workflow>` for production and `github-dev-<workflow>` for dev.

```sh
repo=<ORG>/<REPO>
account=$(aws sts get-caller-identity --query Account --output text)
for env in production dev; do
  prefix=""; [ "$env" = dev ] && prefix="dev-"
  gh api -X PUT "repos/$repo/environments/$env"
  gh variable set AWS_REGION --repo "$repo" --env "$env" --body us-east-1
  for pair in REGISTRIES:registries SKILLS:skills AGENTS:agents QUICK_CONFIG:quick-config KIRO_CONFIG:kiro-config USAGE_LOGGING:usage-logging; do
    gh variable set "${pair%%:*}_DEPLOY_ROLE_ARN" --repo "$repo" --env "$env" --body "arn:aws:iam::${account}:role/github-${prefix}${pair##*:}"
  done
  gh variable set CONTENT_SYNC_ROLE_ARN --repo "$repo" --env "$env" --body "arn:aws:iam::${account}:role/github-${prefix}content-sync"
done
gh variable set SCAN_ROLE_ARN --repo "$repo" --env dev --body "arn:aws:iam::${account}:role/github-dev-scan"
gh secret set AWS_ACCOUNT_ID --repo "$repo" --body "$account"    # so that GitHub masks it in logs
```

The environment names must match the role trust exactly. Protect `production` in the repository's settings: allow only release tags, and require a reviewer if you want one. For `dev`, allow `main` and the branches you test from.

On a first setup, deploy in this order: the registries, the devops-content server, the content sync, the registries again, then the rest.
