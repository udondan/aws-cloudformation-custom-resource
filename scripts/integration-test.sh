#!/usr/bin/env bash
# Deploys the test stack twice, checks that the second deploy ran the update
# handler (parameter version 2) and destroys the stack. Creates real resources
# in the AWS account of the current credentials.
set -euo pipefail

: "${AWS_REGION:?AWS_REGION must be set}"
parameter_name=CustomResourceTestParameter

mise run test:build
mise run test:deploy
mise run test:deploy

version=$(aws ssm get-parameter \
  --region "${AWS_REGION}" \
  --name "${parameter_name}" \
  --query "Parameter.Version" \
  --output text)

if [[ "${version}" -ne 2 ]]; then
  echo "Error: Unexpected version of parameter ${parameter_name}. Got ${version} instead of 2." >&2
  mise run test:destroy
  exit 1
fi

mise run test:destroy
