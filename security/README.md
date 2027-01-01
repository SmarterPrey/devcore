# security

Scans the infrastructure and the container images. Findings are in the repository's **Security** tab, under **Code scanning**, for people with write access.

| Path | Purpose |
|---|---|
| `scan/infrastructure.js` | Checks each CDK app's finished template with [cdk-nag](https://github.com/cdklabs/cdk-nag) |
| `scan/images.js` | Scans the deployed images with Amazon ECR's basic scanning, which is free |
| `scan/images.json` | Each image's stack and Dockerfile |
| `scan/test.js` | Proves that a planted misconfiguration is reported |
| `synth-all.sh` | Writes every app's template for the scan |
| `identifier-patterns.txt` | Shapes of values that must not be published |

[scan.yml](../.github/workflows/scan.yml) runs them. Infrastructure is scanned on every pull request, on `main` and each Monday. Images are scanned each Monday and after each deploy.

## Handle a finding

- **Fix it**, and the finding closes on the next scan. For an image, rebuild on a base image that has the fix.
- **Or dismiss it** in the Security tab, with the reason. It stays dismissed when the code around it moves.

Findings do not fail a run yet. A scan that checks nothing does.

## Add a part

A new CDK app is found by its `cdk.json`. A new Dockerfile must be added to `scan/images.json`, or the image scan fails and says so.

## Run it locally

Install each part with `npm ci` first. This needs no AWS access:

```sh
security/synth-all.sh /tmp/templates
node security/scan/infrastructure.js . /tmp/templates /tmp/infrastructure.sarif
```

## Access

The image scan signs in with the role in the `dev` environment's `SCAN_ROLE_ARN` variable, which [github-oidc-setup](../github-oidc-setup) creates. The role can read two stacks' templates, start a scan and read its findings.
