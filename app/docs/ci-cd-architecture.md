# CI/CD architecture: auto-monitor

This document describes what the pipeline delivers, based on the real repository.
It contains no secret values.

## Components

| Component | Folder | Technology | Data store | Host port | Health endpoint |
| --- | --- | --- | --- | --- | --- |
| frontend | frontend/ | Nuxt 3, Vue 3, Tailwind | none directly | 3000 | /api/_health |
| backend | backend/ | Java 21, Spring Boot 3.4.4, Maven | MySQL | none (8080 inside the network) | /actuator/health/readiness |
| agent | agent/ | Python, FastAPI | PostgreSQL | none (8000 inside the network) | /readyz |
| ws-gateway | ws-gateway/ | Node.js, TypeScript | none | 4000 | /readyz |
| postgres | image only | pgvector/pgvector:pg16 | not applicable | none | pg_isready plus a query |
| mysql | image only | mysql:8.4 | not applicable | none | mysqladmin ping plus a query |

The two databases are pulled from public images. Only the four application components are built from source.

## Dependencies

- MySQL is used by the backend.
- PostgreSQL is used by the agent.
- Startup order in docker-compose.yml: mysql, then backend, then agent (also needs postgres) and ws-gateway, then frontend.
- Each service waits for its dependency to be healthy, not just started.

## Build commands

| Component | Command |
| --- | --- |
| frontend | npm ci, then npm run build |
| backend | mvn -B package -DskipTests (no Maven wrapper in the repo, so run in a Maven image with Java 21) |
| agent | docker build -f agent/Dockerfile agent/ |
| ws-gateway | npm ci, then npm run build |

## Test commands

| Component | Command | Notes |
| --- | --- | --- |
| frontend | npm run typecheck | No unit test script exists yet |
| backend | mvn -B test | Tests are under backend/src/test |
| agent | python -m pytest -q, ruff check . | pytest settings are in agent/pyproject.toml |
| ws-gateway | npm test | Runs vitest |

## Image names

The pipeline publishes one image per component, tagged with the commit SHA:

- $CI_REGISTRY_IMAGE/frontend:$CI_COMMIT_SHA
- $CI_REGISTRY_IMAGE/backend:$CI_COMMIT_SHA
- $CI_REGISTRY_IMAGE/agent:$CI_COMMIT_SHA
- $CI_REGISTRY_IMAGE/ws-gateway:$CI_COMMIT_SHA

## Required environment variables

Names only. Real values live in GitLab CI/CD variables or a local .env file that is never committed.

| Variable | Used by | Secret |
| --- | --- | --- |
| PG_USER, PG_PASSWORD | postgres, agent | password is secret |
| MYSQL_USER, MYSQL_PASSWORD, MYSQL_ROOT_PASSWORD | mysql, backend | passwords are secret |
| INTERNAL_API_TOKEN | backend, agent, ws-gateway | yes |
| JWT_PRIVATE_KEY | backend | yes |
| ENCRYPTION_KEY | backend | yes |
| ADMIN_USERNAME, ADMIN_PASSWORD | backend | password is secret, defaults to admin in compose |
| MISTRAL_API_KEY, OPENAI_API_KEY, GEMINI_API_KEY | agent | yes |
| LLM_PROVIDER_ORDER, LLM_PROVIDER, LLM_DAILY_TOKEN_BUDGET, HEARTBEAT_MINUTES | agent | no |
| PUBLIC_URL, PUBLIC_WS_URL | ws-gateway, frontend | no |

## Job independence

- The four component test jobs do not depend on each other and can run in parallel.
- Image builds start only after all required tests pass.
- Publishing starts only after the image builds succeed.

## Known gaps

- The frontend has no unit test script.
- Python test and runtime dependencies share one requirements file.
- The backend has no Maven wrapper.
- docker-compose.yml uses fixed container names, a fixed subnet and bind mounts, so only one copy of the stack can run on a Docker host.

## Final pipeline design

- The application lives in the project `root/auto-monitor`. The pipeline is defined in a separate project, `root/ci-config`, in `pipelines/main.yml`. The application project points to it with the CI/CD configuration file setting `pipelines/main.yml@root/ci-config`, so the source repository contains no `.gitlab-ci.yml`.
- Stages: validate, test, package.
- Triggers (workflow rules): merge request events, branch pushes (skipped when the branch already has an open merge request, so one push gives one pipeline), and manual runs from the web.
- Jobs: `validate:compose`; unit tests `test:ws-gateway`, `test:agent`, `test:backend`, `test:frontend` (typecheck and build); integration tests `test:integration:postgres` and `test:integration:mysql`; `package:images`, one matrix job over the four components that builds, pushes and pulls back each image.
- Images are tagged with the full commit SHA. Example: `ws-gateway:f4d1ad0c372bad1eb68babf756a5cf1be7905c82`.
- Runner: Docker executor on the VPS, one job at a time. Docker-in-Docker is used for image builds, which needs a privileged runner.
- Caching: dependency caches keyed on the lockfiles, and a registry-backed Docker layer cache (tag `buildcache` in each repository).
- Test reports: JUnit XML artifacts, shown in the pipeline's Tests tab (24 tests: ws-gateway 4, agent 15, backend 5).
- Integration tests: PostgreSQL loads the repository's `postgres/init.sql` and queries `agent_state`; MySQL applies the backend's Flyway migrations. Both use disposable service containers.

## Local startup findings

Starting the full stack with Docker Compose on Docker Desktop for macOS exposed three problems. Each is fixed in `docker-compose.override.yml`, which Compose merges automatically.

1. PostgreSQL stored its data in a bind mount, which fails PostgreSQL's data-directory ownership check on macOS. Fix: a named volume.
2. The backend's readiness check includes the agent, and the agent waited for the backend to be healthy, so the stack could not start. Fix: the agent no longer waits for the backend.
3. The frontend health check used `localhost`, which resolves to IPv6 in the Alpine image while the server listens on IPv4. Fix: use `127.0.0.1`.

Local results: all six containers healthy, `scripts/check.sh` checks all OK, `make test` passes. Cold local build of the four images: 9 min 38 s.

## Performance

| Run | Setup | Total |
| --- | --- | --- |
| Baseline | No caches | 15 min 50 s |
| Dependency cache, first run | Dependency cache only | 12 min 38 s |
| Dependency cache, repeat | Same code | 13 min 55 s |
| Layer cache, repeat | Registry layer cache, same code | 5 min 28 s |
| Layer cache, one file changed | Only ws-gateway changed | 5 min 49 s |

The layer cache cut the repeat run by about 60% against the previous repeat run. The dependency cache alone gave no clear gain. Later runs on other branches took 9 to 17 minutes and were not analysed.

Image sizes in the registry (compressed): frontend 59.12 MiB, backend 128.12 MiB, agent 109.85 MiB, ws-gateway 59.28 MiB.

## Known gaps and assumptions

- Integration tests check that each database accepts the application's real schema. They do not test the Java or Python code's persistence behaviour.
- The frontend has no unit tests. Python runtime and test dependencies share one requirements file. The backend has no Maven wrapper.
- Docker-in-Docker needs a privileged runner. The registry uses plain HTTP, with no domain or HTTPS. Registry cleanup is disabled.
- Build and push are combined in one job per component. Pipeline commands are inline in `ci-config`; `Makefile` and `scripts/ci/` are the local developer interface in the application repository. These were choices made without teacher confirmation.
- The runner token was shown in a screenshot and should be rotated.
