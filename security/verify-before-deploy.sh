#!/usr/bin/env bash
set -uo pipefail
FILE="${1:?usage: verify-before-deploy.sh digests-file}"
REPO="AroTech23/clo4-secure-supply-chain"
IDENTITY="^https://github.com/AroTech23/clo4-secure-supply-chain/.github/workflows/secure-pipeline.yml@refs/heads/main$"
ISSUER="https://token.actions.githubusercontent.com"
fail=0
while read -r name digest; do
  ref="ghcr.io/arotech23/${name}@${digest}"
  if cosign verify --certificate-identity-regexp "$IDENTITY" --certificate-oidc-issuer "$ISSUER" "$ref" >/dev/null 2>&1 \
     && gh attestation verify "oci://${ref}" -R "$REPO" >/dev/null 2>&1; then
    echo "PASS  ${name}"
  else
    echo "FAIL  ${name}"
    fail=1
  fi
done < "$FILE"
exit $fail
