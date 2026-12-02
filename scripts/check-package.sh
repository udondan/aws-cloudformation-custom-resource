#!/usr/bin/env bash
# Checks the content of the npm package. Publishes nothing.
set -euo pipefail

expected_files=5

bunx tsc -p tsconfig.publish.json
output=$(npm pack --dry-run 2>&1)
echo "${output}"

for file in src/index.js src/index.d.ts; do
  if ! grep -q "${file}" <<<"${output}"; then
    echo "❌ ${file} is NOT included in the package" >&2
    exit 1
  fi
done

file_count=$(grep -o "npm notice total files:\s*[0-9]\+" <<<"${output}" | awk '{print $NF}')
if [[ "${file_count}" -ne ${expected_files} ]]; then
  echo "❌ Package contains ${file_count} files instead of ${expected_files}" >&2
  exit 1
fi
