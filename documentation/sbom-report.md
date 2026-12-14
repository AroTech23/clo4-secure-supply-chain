# SBOM report

## What was generated

Syft 1.57.2 scanned the four application images and produced one SPDX JSON document for each. The same scan runs in CI (GitHub Actions workflow secure-pipeline) and stores each SBOM as a build artifact named sbom-backend, sbom-agent, sbom-frontend and sbom-ws-gateway. The backend SBOM built in CI had 154 entries, the same as the one built locally.

## Entries per image

| Image | Base and stack | SPDX entries | By package type | Unknown license |
| --- | --- | --- | --- | --- |
| monitor-backend | Alpine, Java Spring Boot | 154 | 79 maven, 73 apk, 1 oci, 1 generic | 41 |
| monitor-agent | Debian, Python | 165 | 118 deb, 39 pypi, 1 oci, 1 generic (6 entries have no package URL) | 20 |
| monitor-frontend | Alpine, Node.js | 240 | 219 npm, 19 apk, 1 oci, 1 generic | 3 |
| monitor-ws-gateway | Alpine, Node.js | 222 | 201 npm, 19 apk, 1 oci, 1 generic | 3 |

The oci entry is the image itself. Each document has one DESCRIBES relationship pointing at it.

## What the entries contain

Every package has a name, a version, a unique SPDX ID that encodes its type and a short hash, a declared license (or NOASSERTION when none is declared) and a package URL (purl) that identifies it in its ecosystem. Example from the backend: HikariCP 5.1.0, a maven package under Apache-2.0.

The backend document has 1,809 relationships: 1,375 CONTAINS, 279 DEPENDENCY_OF, 154 OTHER and 1 DESCRIBES.

## Observations

- The agent image is the largest by operating system packages, with 118 Debian packages. The backend, frontend and gateway images use Alpine and carry far fewer.
- The frontend and the gateway are mostly npm libraries (219 and 201).
- Notable backend components: spring-core 6.2.5, tomcat-embed-core 10.1.39, jackson-databind 2.18.3.
- Backend licenses, most common first: 41 NOASSERTION, 23 Apache-2.0, 16 GPL-3.0-or-later, 12 MIT, 8 GPL-2.0-only, 8 BSD-3-Clause. The GPL entries come from operating system tools in the Alpine layer.
- The packages with NOASSERTION have no declared license. They need a manual check before any redistribution.

## Limits

An SBOM lists what is inside an image. It does not say whether a version is vulnerable. A vulnerability scanner reads the SBOM for that. The SBOMs here describe the images as built on the dates of the scans, and a rebuild can change them when base images move.
