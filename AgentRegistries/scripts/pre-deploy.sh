#!/usr/bin/env bash
# Prints extra CDK arguments for the deploy, on stdout.
#
# The devops-content record needs that server's endpoint. If its stack is not deployed yet, print
# nothing: the record is skipped and added on the next registries deploy.
set -euo pipefail
url=$(aws cloudformation describe-stacks --stack-name "${STACK_PREFIX:-}DevopsContentMcpStack" \
  --query "Stacks[0].Outputs[?OutputKey=='McpUrl'].OutputValue" --output text 2>/dev/null || true)
if [ -n "$url" ] && [ "$url" != "None" ]; then echo "-c devopsContentMcpUrl=$url"; fi
