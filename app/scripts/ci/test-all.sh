#!/usr/bin/env sh
# Runs every component's tests. Returns non-zero if any required test fails.
set -e
cd "$(dirname "$0")/../.."
for c in frontend agent ws-gateway backend; do
  ./scripts/ci/test-component.sh "$c"
done
echo "All required tests passed"
