#!/usr/bin/env bash
# Runs after the stack deploys: uploads the allow-list and refreshes the CDN. What it prints on
# stdout is added to the run summary.
set -euo pipefail
out() {
  aws cloudformation describe-stacks --stack-name "${STACK_PREFIX:-}KiroEnterpriseConfigStack" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text
}
bucket=$(out ConfigBucketName)
dist=$(out DistributionId)
aws s3 cp mcp-registry.json "s3://$bucket/mcp-registry.json" --content-type application/json >&2
aws cloudfront create-invalidation --distribution-id "$dist" --paths /mcp-registry.json >/dev/null
echo "Allow-list URL: $(out AllowListUrl)"
