# Image signing and signature verification

## Method

The four images were built and pushed to GHCR by the secure-pipeline workflow (run 49241268405). They were signed from a workstation with Cosign 3.1.4 and a key pair created with cosign generate-key-pair. The private key (cosign.key) is protected by a password and is excluded from Git. The public key is in security/verification/cosign.pub.

Each image was signed by its digest, not by its tag. A tag such as v1 can be moved to another image later. A digest identifies one exact image.

The digests are listed in security/verification/digests.txt.

## Results

| Image | Signed | Verification against cosign.pub |
| --- | --- | --- |
| monitor-backend | yes | passed |
| monitor-agent | yes | passed |
| monitor-ws-gateway | yes | passed |
| monitor-frontend | yes | passed |

Each verification reported three checks: the Cosign claims were validated, the claim exists in the transparency log (checked offline), and the signature was verified against the public key. The full output for each image is in security/verification/monitor-NAME-verify.txt.

## Failure tests

1. Unsigned image. Before it was signed, monitor-agent was verified with the trusted public key. Cosign answered "no signatures found". An image without a signature cannot be trusted, so verification fails.
2. Wrong key. monitor-backend, which is signed, was verified with a second public key that did not sign it. Verification failed with a transparency log certificate mismatch. The output is in security/verification/wrong-key-test.txt. A signature only counts when it matches the key you trust.

## Why this matters

Verification before deployment stops two cases: an image that nobody signed, and an image signed by someone other than the trusted build process. If an attacker replaces an image in the registry, the new content has a different digest and no valid signature from the trusted key.

## Notes and limits

- Cosign wrote each signing event to the public Sigstore transparency log. The log holds the image digest and the signature, no secrets.
- Signing was done manually from a workstation for this lab. The CI signing stage is added in the next step.
- Key based signing depends on keeping cosign.key safe. If it leaks, an attacker can sign images that pass verification. Keyless signing with the CI OIDC identity avoids a long lived private key and is the better choice for production.

## Keyless signing in CI

The workflow also signs every image by digest in CI, using Cosign with the workflow's OIDC identity (Sigstore keyless signing). No private key file is involved. Verification checks the identity instead of a public key:

cosign verify --certificate-identity-regexp "^https://github.com/AroTech23/clo4-secure-supply-chain/" --certificate-oidc-issuer https://token.actions.githubusercontent.com IMAGE@DIGEST

For monitor-backend at digest sha256:bf727be578e4d79827969462206e7cffd1473a6957ebe943079a83932f2f3802 the verification passed: the claims were validated, the transparency log record was verified offline, and the signing certificate chained to a trusted authority. The output is in security/verification/keyless-verify-backend.txt.

The manual key based signatures from the first part cover the images built in the first workflow run. The CI signatures cover the images built later. A tag that moves does not affect either, because both are tied to digests.
