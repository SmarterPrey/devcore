#!/usr/bin/env bash
# Prints extra CDK arguments for the deploy, on stdout. Anything else goes to stderr.
#
# The runtime accepts sign-in tokens from the Kiro registry's user pool. Read the pool and client from
# that stack; if it is not deployed yet, print nothing and the runtime stays on IAM auth until the
# next deploy.
set -euo pipefail
out() {
  aws cloudformation describe-stacks --stack-name "${STACK_PREFIX:-}KiroAgentGatewayStack" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text 2>/dev/null || true
}
pool=$(out UserPoolId)
client=$(out KiroClientId)
if [ -n "$pool" ] && [ "$pool" != "None" ] && [ -n "$client" ] && [ "$client" != "None" ]; then
  echo "-c jwtDiscoveryUrl=https://cognito-idp.${AWS_REGION}.amazonaws.com/${pool}/.well-known/openid-configuration -c jwtAllowedClients=${client}"
else
  echo "::warning::KiroAgentGatewayStack not found; deploying with IAM auth" >&2
fi
