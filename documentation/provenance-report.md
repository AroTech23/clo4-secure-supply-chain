# SLSA provenance report

## SBOM versus provenance

An SBOM describes what is inside an image. The backend SBOM lists 153 packages. Provenance describes how the image was produced: from which source, by which workflow, on which builder. The two answer different questions and are used together.

## How provenance is generated

The workflow .github/workflows/secure-pipeline.yml runs on GitHub Actions with these permissions: contents read, packages write, id-token write, attestations write. For each of the four images it builds and pushes the image, takes the image digest from the push step, then calls actions/attest-build-provenance with the image name, the digest and push-to-registry enabled. The attestation is signed with a short lived certificate tied to the workflow identity, and it is stored with the image in GHCR.

## Selected image: monitor-backend

| Field | Value |
| --- | --- |
| Subject | ghcr.io/arotech23/monitor-backend |
| Digest | sha256:bf727be578e4d79827969462206e7cffd1473a6957ebe943079a83932f2f3802 |
| Predicate type | https://slsa.dev/provenance/v1 |
| Build type | https://actions.github.io/buildtypes/workflow/v1 |
| Source repository | https://github.com/AroTech23/clo4-secure-supply-chain |
| Source revision (commit) | 47fda6931b78464d40c4ebe322ce469f10f2980c |
| Workflow | .github/workflows/secure-pipeline.yml at refs/heads/main |
| Builder identity | the same workflow, https://github.com/AroTech23/clo4-secure-supply-chain/.github/workflows/secure-pipeline.yml@refs/heads/main |
| Verification | gh attestation verify: succeeded, 1 attestation matched |

The policy that gh enforced: predicate type must be SLSA provenance v1, repository owner AroTech23, repository clo4-secure-supply-chain, signer identity inside that repository, and the GitHub Actions token issuer. The raw output is in security/verification/backend-provenance.json.

## Experiments

1. Expected repository and workflow. Verification succeeded.
2. Image checked against another repository. The image was verified against cli/cli, a public repository that did not build it. gh answered "no attestations found". The result is in security/verification/other-repo-test.txt.
3. Wrong workflow. The same image was verified while demanding a signer workflow named other.yml. Verification failed. The tool printed only a short message (verifying with issuer sigstore.dev), without a longer reason. The result is in security/verification/wrong-workflow-test.txt.
4. Two commits compared. Two builds of the backend image were compared through their attestations.

| Image digest (first 12) | Built from commit |
| --- | --- |
| bf727be578e4 | 47fda6931b |
| 9ab134e2b0fa | 492e708cb4 |

Each commit produced a different image, and each attestation names its own commit.

## What is needed to trust a build

To trust an image you need its digest, the repository it was built from, the workflow file and branch, the exact commit, and an attestation signed by the CI identity of that workflow through a trusted issuer. The check fails when any of these does not match.

## Notes and limits

- Provenance shows where and how an image was built. It does not show that the source code or its dependencies are free of flaws.
- Attestations for private repositories need a paid GitHub plan, so the repository is public.
- In the second pipeline run the backend job first failed because Maven could not download a parent POM from Maven Central. Re-running only the failed job fixed it, so it was a download problem and not a code problem.
- The tag v1 moves with each run. The digest does not, so verification always uses the digest.
